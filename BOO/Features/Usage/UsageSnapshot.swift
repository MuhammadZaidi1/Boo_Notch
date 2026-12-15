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
}

struct UsageWindow: Equatable {
    let name: String
    let usedPercent: Double?
    let remainingPercent: Double?
    let usedAmount: Decimal?
    let limitAmount: Decimal?
    let unitLabel: String?
    let resetsAt: Date?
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
