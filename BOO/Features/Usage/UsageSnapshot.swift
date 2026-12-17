import Foundation
import AppKit
import os

enum UsageProviderID: String, CaseIterable, Identifiable {
    case codex
    case claude
    case cursor
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .codex: return "Codex"
        case .claude: return "Claude Code"
        case .cursor: return "Cursor"
        }
    }
}

enum ProviderConnectionStatus: String {
    case connected
    case disconnected
    case reconnectRequired
    case unsupported
    case needsConfig
}

enum UsageSourceKind: String {
    case subscriptionQuota
    case apiSpend
    case tokenCount
    case localEstimate
    case unavailable
}

enum UsageFreshness: String {
    case fresh
    case stale
    case loading
    case error
    case unavailable
    case setupRequired
}

struct UsageWindow: Equatable {
    let name: String
    let usedPercent: Double?
    let remainingPercent: Double?
    let usedAmount: Decimal?
    let limitAmount: Decimal?
    let unitLabel: String?
    let resetsAt: Date?
    /// Length of the limit period when the provider reports it (300 = five hours, 10080 = a week).
    var periodMinutes: Int? = nil
}

struct UsageSnapshot: Equatable {
    let provider: UsageProviderID
    let accountLabel: String?
    let planLabel: String?
    let windows: [UsageWindow]
    let refreshedAt: Date
    let sourceKind: UsageSourceKind
    let freshness: UsageFreshness
    let statusMessage: String?
}

protocol UsageProvider {
    var providerID: UsageProviderID { get }
    func connectionStatus() async -> ProviderConnectionStatus
    func refreshUsage() async throws -> UsageSnapshot
    func disconnect() async throws
}

extension UsageWindow {
    /// "resets in 2h 14m" within a day, otherwise "resets Fri 14:00". Nil when the provider gave no reset time.
    func resetLabel(now: Date = Date()) -> String? {
        guard let resetsAt else { return nil }
        let s = resetsAt.timeIntervalSince(now)
        if s <= 0 { return "resets now" }
        if s < 86_400 {
            let h = Int(s) / 3600, m = (Int(s) % 3600) / 60
            return h > 0 ? "resets in \(h)h \(m)m" : "resets in \(m)m"
        }
        let f = DateFormatter()
        f.dateFormat = "EEE HH:mm"
        return "resets " + f.string(from: resetsAt)
    }

    static func periodName(minutes: Int?) -> String {
        guard let m = minutes else { return "Usage" }
        if m == 300 { return "5-hour session" }
        if m == 10_080 { return "Weekly" }
        if m % 1440 == 0 { return "\(m / 1440)-day" }
        if m % 60 == 0 { return "\(m / 60)-hour" }
        return "\(m)-minute"
    }
}

// MARK: - Provider connections

enum ConnectState: Equatable {
    case unknown, notInstalled, signedOut, waiting, connected
    case failed(String)
}

/// Technical detail (why a provider had no data, raw errors) goes here, never into the usage UI.
let usageLog = Logger(subsystem: "app.boo.companion", category: "usage")

enum CLITools {
    nonisolated static func run(_ exe: String, _ args: [String], timeout: TimeInterval = 20) -> (status: Int32, out: Data)? {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: exe)
        p.arguments = args
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = Pipe()
        p.standardInput = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return nil }
        let killer = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        killer.cancel()
        return (p.terminationStatus, data)
    }

    /// Known install locations first, then the PATH a login shell (the user's Terminal) would see.
    nonisolated static func find(_ name: String, extra: [String] = []) -> String? {
        let fm = FileManager.default
        let home = NSHomeDirectory()
        let known = extra + [home + "/.local/bin/\(name)", "/opt/homebrew/bin/\(name)", "/usr/local/bin/\(name)",
                             home + "/.npm-global/bin/\(name)", home + "/.bun/bin/\(name)"]
        if let hit = known.first(where: { fm.isExecutableFile(atPath: $0) }) { return hit }
        guard let r = run("/bin/zsh", ["-lc", "command -v \(name)"]), r.status == 0,
              let path = String(data: r.out, encoding: .utf8)?.split(separator: "\n").last.map(String.init),
              fm.isExecutableFile(atPath: path) else { return nil }
        return path
    }

    /// Runs `cli args` in a Terminal window so the user can complete an interactive sign-in.
    @MainActor static func openTerminal(running cli: String, args: [String], banner: String) throws {
        try openTerminal(shell: ([cli] + args).map(shellQuote).joined(separator: " "), banner: banner)
    }

    nonisolated static func shellQuote(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'" }

    /// Runs a shell snippet in a visible Terminal window, so the user sees exactly what is being run.
    @MainActor static func openTerminal(shell command: String, banner: String) throws {
        let script = """
        #!/bin/zsh
        clear
        echo \(shellQuote(banner))
        echo
        \(command)
        echo
        echo "Finished. You can close this window and go back to BOO."
        """
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("BOO-signin-\(UUID().uuidString.prefix(8)).command")
        try script.write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: url.path)
        NSWorkspace.shared.open([url], withApplicationAt: URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app"),
                                configuration: NSWorkspace.OpenConfiguration())
    }
}

/// One provider's sign-in. Connected means the provider's own credentials are present (read from its files, no CLI
/// needed) or its CLI confirms the login. Everything the user needs happens after one Connect press: install page,
/// Terminal sign-in, and detection, all polled until BOO sees the result.
@MainActor
final class CLIConnection: ObservableObject {
    @Published private(set) var state: ConnectState = .unknown
    /// What Connect is currently waiting for, for the one-line progress text.
    @Published private(set) var detail = ""
    let cliName: String
    private let extraPaths: [String]
    private let loginArgs: [String]
    private let banner: String
    private let installURL: URL?
    /// Shell command that installs the CLI. When set, Connect runs it (then the sign-in) in Terminal instead of opening a web page.
    private let installCommand: String?
    private let hasCredentials: @Sendable () -> Bool
    private let signedIn: @Sendable (String) -> Bool
    private var task: Task<Void, Never>?

    init(cliName: String, extraPaths: [String] = [], loginArgs: [String], banner: String, installURL: URL? = nil, installCommand: String? = nil,
         hasCredentials: @escaping @Sendable () -> Bool = { false }, signedIn: @escaping @Sendable (String) -> Bool) {
        self.cliName = cliName
        self.extraPaths = extraPaths
        self.loginArgs = loginArgs
        self.banner = banner
        self.installURL = installURL
        self.installCommand = installCommand
        self.hasCredentials = hasCredentials
        self.signedIn = signedIn
    }

    func mark(_ s: ConnectState) { if state != .waiting { state = s } }

    func cliPath() async -> String? {
        let (n, e) = (cliName, extraPaths)
        return await Task.detached { CLITools.find(n, extra: e) }.value
    }

    /// Credentials on disk win; the CLI is only asked when there are none.
    private func authorized(_ cli: String?) async -> Bool {
        let (creds, ok) = (hasCredentials, signedIn)
        return await Task.detached { creds() || (cli.map(ok) ?? false) }.value
    }

    /// Re-reads the real state without starting anything.
    func check() async {
        guard state != .waiting else { return }
        let cli = await cliPath()
        if await authorized(cli) { state = .connected } else { state = cli == nil ? .notInstalled : .signedOut }
    }

    func isSignedIn() async -> Bool { await authorized(await cliPath()) }

    func connect() {
        task?.cancel()
        task = Task { [weak self] in await self?.run() }
    }

    func cancel() {
        task?.cancel()
        task = nil
        state = .unknown
        Task { await check() }
    }

    func reset() { task?.cancel(); task = nil; state = .unknown }

    private func run() async {
        var cli = await cliPath()
        if await authorized(cli) { state = .connected; return }
        state = .waiting
        if cli == nil, let installCommand {
            // Not installed, and we know how to install it: one Terminal window installs the CLI, then signs in.
            detail = "Installing \(cliName) in Terminal…"
            let login = (["\"$HOME/.local/bin/\(cliName)\""] + loginArgs.map(CLITools.shellQuote)).joined(separator: " ")
            do { try CLITools.openTerminal(shell: "\(installCommand) && \(login)", banner: banner) } catch {
                usageLog.error("Opening Terminal failed: \(error.localizedDescription)")
                state = .failed("Couldn’t open Terminal.")
                return
            }
            for _ in 0..<300 { // up to 10 minutes
                try? await Task.sleep(for: .seconds(2))
                if Task.isCancelled { return }
                if await authorized(await cliPath()) { state = .connected; return }
            }
            state = .failed("Sign-in wasn’t completed. Press Connect to try again.")
            return
        }
        if cli == nil {
            // Not installed: open the install page, then carry on by itself once the CLI (or a login) appears.
            detail = "Install \(cliName) to continue…"
            if let installURL { NSWorkspace.shared.open(installURL) }
            for _ in 0..<300 { // up to 10 minutes
                try? await Task.sleep(for: .seconds(2))
                if Task.isCancelled { return }
                cli = await cliPath()
                let signed = await authorized(nil)
                if cli != nil || signed { break }
            }
            let signed = await authorized(nil)
            guard cli != nil || signed else { state = .failed("Connect didn’t finish. Press Connect to try again."); return }
            if await authorized(cli) { state = .connected; return }
        }
        guard let cli else { return }
        detail = "Finish signing in in the Terminal window…"
        do { try CLITools.openTerminal(running: cli, args: loginArgs, banner: banner) } catch {
            usageLog.error("Opening Terminal failed: \(error.localizedDescription)")
            state = .failed("Couldn’t open Terminal.")
            return
        }
        for _ in 0..<150 { // up to 5 minutes
            try? await Task.sleep(for: .seconds(2))
            if Task.isCancelled { return }
            if await authorized(cli) { state = .connected; return }
        }
        state = .failed("Sign-in wasn’t completed. Press Connect to try again.")
    }
}
