import Foundation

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
