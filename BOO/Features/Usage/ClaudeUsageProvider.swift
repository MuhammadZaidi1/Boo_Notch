import Foundation

/// Claude Code subscription limits (5-hour + weekly).
/// Source: Claude Code's documented status-line input, which carries `rate_limits.five_hour` and
/// `rate_limits.seven_day` (`used_percentage`, `resets_at`) for Pro/Max subscribers. No API key and no
/// credentials are involved: a small script, installed only when the user turns this on, saves those two
/// objects to a private local file that BOO reads.
@MainActor
final class ClaudeUsageProvider: UsageProvider {
    let providerID: UsageProviderID = .claude

    enum SetupError: LocalizedError {
        case existingStatusLine, unreadableSettings
        var errorDescription: String? {
            switch self {
            case .existingStatusLine: return "Claude Code already has a status line configured. BOO won’t overwrite it — add the line “cat > …” from the Provider page to your own script, or remove yours first."
            case .unreadableSettings: return "Couldn’t read ~/.claude/settings.json as JSON, so BOO left it untouched."
            }
        }
    }

    static let supportDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/BOO")
    private let fm = FileManager.default
    private var dataURL: URL { Self.supportDir.appendingPathComponent("claude-rate-limits.json") }
    private var scriptURL: URL { Self.supportDir.appendingPathComponent("claude-statusline.sh") }
    private var settingsURL: URL { fm.homeDirectoryForCurrentUser.appendingPathComponent(".claude/settings.json") }
    /// Quoted because the path contains a space and Claude Code runs the command through a shell.
    private var command: String { "'" + scriptURL.path + "'" }

    private static let script = """
    #!/bin/sh
    # Installed by BOO. Keeps only Claude Code's subscription rate limits for BOO's usage meters; prints nothing.
    umask 077
    d="$HOME/Library/Application Support/BOO"
    input=$(cat)
    case "$input" in *'"rate_limits"'*)
      mkdir -p "$d"
      if command -v jq >/dev/null 2>&1; then
        printf '%s' "$input" | jq -c '{rate_limits: .rate_limits}' > "$d/claude-rate-limits.json.tmp"
      else
        printf '%s' "$input" > "$d/claude-rate-limits.json.tmp"
      fi
      mv "$d/claude-rate-limits.json.tmp" "$d/claude-rate-limits.json";;
    esac

    """

    func isHookInstalled() -> Bool {
        guard let sl = (readSettings()?["statusLine"]) as? [String: Any] else { return false }
        return sl["command"] as? String == command
    }

    func connectionStatus() async -> ProviderConnectionStatus { isHookInstalled() ? .connected : .needsConfig }

    private func readSettings() -> [String: Any]? {
        guard let data = try? Data(contentsOf: settingsURL) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    /// Adds BOO's status-line script to Claude Code's settings. Refuses to replace one the user already has.
    func installHook() throws {
        var root: [String: Any] = [:]
        if fm.fileExists(atPath: settingsURL.path) {
            guard let obj = readSettings() else { throw SetupError.unreadableSettings }
            root = obj
        }
        if let existing = root["statusLine"], (existing as? [String: Any])?["command"] as? String != command {
            throw SetupError.existingStatusLine
        }
        try fm.createDirectory(at: Self.supportDir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try Self.script.write(to: scriptURL, atomically: true, encoding: .utf8)
        try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: scriptURL.path)
        let backup = settingsURL.appendingPathExtension("boo-backup")
        if fm.fileExists(atPath: settingsURL.path), !fm.fileExists(atPath: backup.path) { try fm.copyItem(at: settingsURL, to: backup) }
        root["statusLine"] = ["type": "command", "command": command]
        try fm.createDirectory(at: settingsURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]).write(to: settingsURL, options: .atomic)
    }

    func disconnect() async throws {
        if isHookInstalled(), var root = readSettings() {
            root["statusLine"] = nil
            try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]).write(to: settingsURL, options: .atomic)
        }
        try? fm.removeItem(at: scriptURL)
        try? fm.removeItem(at: dataURL)
    }

    func refreshUsage() async throws -> UsageSnapshot {
        guard isHookInstalled() else {
            return Self.empty(.setupRequired, "Setup required: turn on Claude usage so Claude Code can share its subscription limits with BOO.")
        }
        guard let data = try? Data(contentsOf: dataURL) else {
            return Self.empty(.unavailable, "Waiting for Claude Code. Limits are reported after the first reply of a session (Pro/Max plans only).")
        }
        let captured = ((try? fm.attributesOfItem(atPath: dataURL.path))?[.modificationDate] as? Date) ?? Date()
        return Self.snapshot(from: data, capturedAt: captured, now: Date())
    }

    private static func empty(_ f: UsageFreshness, _ msg: String) -> UsageSnapshot {
        UsageSnapshot(provider: .claude, accountLabel: nil, planLabel: nil, windows: [], refreshedAt: Date(), sourceKind: .unavailable, freshness: f, statusMessage: msg)
    }

    /// Pure parser (tested). A window whose reset time has passed is dropped, never shown as 0%.
    static func snapshot(from data: Data, capturedAt: Date, now: Date) -> UsageSnapshot {
        let limits = ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any])?["rate_limits"] as? [String: Any]
        var windows: [UsageWindow] = []
        for (key, name, minutes) in [("five_hour", "5-hour session", 300), ("seven_day", "Weekly", 10_080)] {
            guard let w = limits?[key] as? [String: Any], let used = (w["used_percentage"] as? NSNumber)?.doubleValue else { continue }
            let reset = (w["resets_at"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue) }
            if let reset, reset <= now { continue }
            windows.append(UsageWindow(name: name, usedPercent: used, remainingPercent: max(0, 100 - used), usedAmount: nil, limitAmount: nil,
                                       unitLabel: nil, resetsAt: reset, periodMinutes: minutes))
        }
        guard !windows.isEmpty else {
            return UsageSnapshot(provider: .claude, accountLabel: nil, planLabel: nil, windows: [], refreshedAt: capturedAt, sourceKind: .unavailable,
                                 freshness: .unavailable, statusMessage: "Claude Code reported no active subscription limits (API-key accounts have none; a window may have just reset).")
        }
        let stale = now.timeIntervalSince(capturedAt) > 900
        return UsageSnapshot(provider: .claude, accountLabel: nil, planLabel: "Subscription", windows: windows, refreshedAt: capturedAt, sourceKind: .subscriptionQuota,
                             freshness: stale ? .stale : .fresh, statusMessage: stale ? "Updates while Claude Code is in use." : nil)
    }
}
