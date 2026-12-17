import Foundation
import IOKit
import IOKit.pwr_mgt
import Combine
import AppKit

@MainActor
final class KeepAwakeManager: ObservableObject {
    private let preferences: AppPreferences
    @Published private(set) var isActive = false
    @Published private(set) var endsAt: Date?
    @Published private(set) var statusText = "Your Mac sleeps as usual"
    @Published var selectedHours: Double = 4

    private var assertionID: IOPMAssertionID = 0
    private var timer: Timer?

    init(preferences: AppPreferences) {
        self.preferences = preferences
        _ = Self.runPmset(0) // undo a disablesleep left behind by a crash; silent no-op if the rule isn't installed
    }

    // Lid-close sleep ignores IOPMAssertions; only `pmset disablesleep` stops it, and that needs root.
    // One admin prompt (first Start only) installs a sudoers rule limited to exactly those two pmset
    // commands; afterwards `sudo -n` flips it without any password.
    private nonisolated static let sudoersPath = "/etc/sudoers.d/boo-keepawake"
    private var lidGuardActive = false

    private nonisolated static func runPmset(_ value: Int) -> Bool {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/sudo")
        p.arguments = ["-n", "/usr/bin/pmset", "-a", "disablesleep", String(value)]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return false }
        p.waitUntilExit()
        return p.terminationStatus == 0
    }

    /// Asks for the admin password once, to install the narrow sudoers rule.
    private nonisolated static func installSudoersRule() -> Bool {
        let user = NSUserName()
        guard user.range(of: "^[A-Za-z0-9_.-]+$", options: .regularExpression) != nil else { return false }
        let rule = "\(user) ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1"
        let shell = "t=$(mktemp) && printf '%s\\n' '\(rule)' > \"$t\" && /usr/sbin/visudo -cf \"$t\" && install -m 0440 -o root -g wheel \"$t\" \(sudoersPath); r=$?; rm -f \"$t\"; exit $r"
        let script = "do shell script \"\(shell.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\""))\" with administrator privileges"
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-e", script]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return false }
        p.waitUntilExit()
        return p.terminationStatus == 0
    }

    /// First-launch request, so Start never has to ask later. Does nothing if the rule is already in place.
    func requestLidGuardPermission() async {
        let ready = await Task.detached { Self.runPmset(0) || Self.installSudoersRule() }.value
        if !ready { statusText = "Administrator permission needed" }
    }

    private func engageLidGuard() {
        guard !lidGuardActive else { return }
        Task.detached {
            let ok = Self.runPmset(1) || (Self.installSudoersRule() && Self.runPmset(1))
            await MainActor.run { [weak self] in
                guard let self, self.isActive else { return }
                self.lidGuardActive = ok
                if ok { self.statusText += " · stays awake with lid closed"; return }
                self.stop()
                self.statusText = "Administrator permission needed"
                let alert = NSAlert()
                alert.messageText = "Permission needed"
                alert.informativeText = "Keep Awake needs your administrator password, once, to keep your Mac running with the lid closed."
                alert.addButton(withTitle: "Allow…")
                alert.addButton(withTitle: "Cancel")
                if alert.runModal() == .alertFirstButtonReturn { self.start() }
            }
        }
    }

    func start(durationHours: Double? = nil) {
        releaseAssertion()
        let hours = durationHours ?? selectedHours
        let seconds = hours * 3600
        endsAt = Date().addingTimeInterval(seconds)
        let assertionName = "BOO Keep Awake" as CFString
        let type: CFString = preferences.keepScreenOn
            ? kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString
            : kIOPMAssertionTypePreventUserIdleSystemSleep as CFString
        let status = IOPMAssertionCreateWithName(type, IOPMAssertionLevel(kIOPMAssertionLevelOn), assertionName, &assertionID)
        isActive = status == kIOReturnSuccess
        statusText = isActive ? "Keep Awake on until \(endsAt.map { Self.fmt.string(from: $0) } ?? "?")" : "Failed to create power assertion"
        if isActive { engageLidGuard() }
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let ends = self.endsAt else { return }
                if Date() >= ends { self.stop() }
                else if !self.preferences.keepScreenOn, Self.lidIsClosed { Self.sleepDisplay() }
            }
        }
        timer?.tolerance = 1
    }

    /// Re-applies the assertion type when "Keep the screen on" changes mid-session.
    func refreshAssertion() {
        guard isActive, let ends = endsAt else { return }
        start(durationHours: max(0.01, ends.timeIntervalSinceNow / 3600))
    }

    func stop() {
        if lidGuardActive { _ = Self.runPmset(0) }
        lidGuardActive = false
        releaseAssertion()
    }

    private func releaseAssertion() {
        if assertionID != 0 {
            IOPMAssertionRelease(assertionID)
            assertionID = 0
        }
        timer?.invalidate()
        timer = nil
        isActive = false
        endsAt = nil
        statusText = "Your Mac sleeps as usual"
    }

    func handleFocusState(_ state: TimerEngineState) {
        guard preferences.keepAwakeDuringFocus else { return }
        if case .runningFocus = state {
            if !isActive { start(durationHours: Double(preferences.focusMinutes) / 60.0 + 0.1) }
        }
    }

    private static var lidIsClosed: Bool {
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != 0 else { return false }
        defer { IOObjectRelease(root) }
        return (IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Bool) ?? false
    }

    // SleepDisabled keeps the panel lit with the lid shut; without "keep screen on" turn it off ourselves.
    private static func sleepDisplay() {
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/pmset"); p.arguments = ["displaysleepnow"]
        try? p.run()
    }

    private static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.timeStyle = .short
        return f
    }()
}
