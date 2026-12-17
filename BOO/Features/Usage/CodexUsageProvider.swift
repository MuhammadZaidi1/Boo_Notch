import Foundation

/// Codex subscription limits. Source: the `rate_limits` snapshot Codex itself writes into its local session
/// logs (`~/.codex/sessions/…/rollout-*.jsonl`, `token_count` events: primary/secondary window with
/// used_percent, window_minutes, resets_at). Read-only, no network, no tokens, no API key. The value is as
/// fresh as the last Codex activity, and each window is labelled by its real length, so weekly-only plans work.
@MainActor
final class CodexUsageProvider: UsageProvider {
    let providerID: UsageProviderID = .codex
    private let fm = FileManager.default

    private var sessionsDir: URL {
        let home = ProcessInfo.processInfo.environment["CODEX_HOME"].map { URL(fileURLWithPath: $0) }
            ?? fm.homeDirectoryForCurrentUser.appendingPathComponent(".codex")
        return home.appendingPathComponent("sessions")
    }

    func connectionStatus() async -> ProviderConnectionStatus {
        fm.fileExists(atPath: sessionsDir.path) ? .connected : .unsupported
    }

    func disconnect() async throws {}

    func refreshUsage() async throws -> UsageSnapshot {
        guard fm.fileExists(atPath: sessionsDir.path) else {
            return Self.empty("No Codex data found (~/.codex/sessions). Sign in and use Codex once, then refresh.")
        }
        for file in newestRollouts(limit: 8) {
            if let snap = Self.snapshot(fromTail: tail(of: file), fileDate: modDate(file), now: Date()) { return snap }
        }
        return Self.empty("Codex hasn’t reported subscription limits yet. They appear after your next Codex reply.")
    }

    private static func empty(_ msg: String) -> UsageSnapshot {
        UsageSnapshot(provider: .codex, accountLabel: nil, planLabel: nil, windows: [], refreshedAt: Date(), sourceKind: .unavailable, freshness: .unavailable, statusMessage: msg)
    }

    private func modDate(_ u: URL) -> Date { ((try? fm.attributesOfItem(atPath: u.path))?[.modificationDate] as? Date) ?? Date() }

    /// Date-ordered layout is YYYY/MM/DD/rollout-<timestamp>.jsonl, so name order is time order.
    private func newestRollouts(limit: Int) -> [URL] {
        func children(_ u: URL) -> [URL] {
            ((try? fm.contentsOfDirectory(at: u, includingPropertiesForKeys: nil)) ?? []).sorted { $0.lastPathComponent > $1.lastPathComponent }
        }
        var out: [URL] = []
        outer: for y in children(sessionsDir) { for m in children(y) { for d in children(m) {
            for f in children(d) where f.pathExtension == "jsonl" { out.append(f); if out.count >= limit { break outer } }
        } } }
        return out
    }

    private func tail(of url: URL, bytes: UInt64 = 2_000_000) -> String {
        guard let h = try? FileHandle(forReadingFrom: url) else { return "" }
        defer { try? h.close() }
        guard let size = try? h.seekToEnd() else { return "" }
        try? h.seek(toOffset: size > bytes ? size - bytes : 0)
        return String(decoding: (try? h.readToEnd()) ?? Data(), as: UTF8.self)
    }

    /// Pure parser (tested): newest `token_count` event that carries rate limits.
    static func snapshot(fromTail text: String, fileDate: Date, now: Date) -> UsageSnapshot? {
        for line in text.split(separator: "\n").reversed() where line.contains("\"rate_limits\"") && line.contains("token_count") {
            guard let obj = (try? JSONSerialization.jsonObject(with: Data(line.utf8))) as? [String: Any],
                  let payload = obj["payload"] as? [String: Any],
                  let limits = payload["rate_limits"] as? [String: Any] else { continue }
            let captured = (obj["timestamp"] as? String).flatMap(parseDate) ?? fileDate
            var windows: [UsageWindow] = []
            var reset = false
            for key in ["primary", "secondary"] {
                guard let w = limits[key] as? [String: Any], let used = (w["used_percent"] as? NSNumber)?.doubleValue else { continue }
                let minutes = (w["window_minutes"] as? NSNumber)?.intValue
                let resetAt = (w["resets_at"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue) }
                let name = UsageWindow.periodName(minutes: minutes)
                if let resetAt, resetAt <= now {
                    // The window rolled over after the last Codex reply: real usage is unknown, never assume 0%.
                    reset = true
                    windows.append(UsageWindow(name: name, usedPercent: nil, remainingPercent: nil, usedAmount: nil, limitAmount: nil, unitLabel: nil, resetsAt: nil, periodMinutes: minutes))
                } else {
                    windows.append(UsageWindow(name: name, usedPercent: used, remainingPercent: max(0, 100 - used), usedAmount: nil, limitAmount: nil, unitLabel: nil, resetsAt: resetAt, periodMinutes: minutes))
                }
            }
            guard !windows.isEmpty else { continue }
            let plan = (limits["plan_type"] as? String)?.capitalized
            let stale = now.timeIntervalSince(captured) > 900
            return UsageSnapshot(provider: .codex, accountLabel: nil, planLabel: plan, windows: windows, refreshedAt: captured, sourceKind: .subscriptionQuota,
                                 freshness: stale ? .stale : .fresh,
                                 statusMessage: reset ? "A limit has reset since Codex was last used; the new usage appears after your next Codex reply." : (stale ? "Updates while Codex is in use." : nil))
        }
        return nil
    }

    private static func parseDate(_ s: String) -> Date? {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.date(from: s) ?? ISO8601DateFormatter().date(from: s)
    }
}
