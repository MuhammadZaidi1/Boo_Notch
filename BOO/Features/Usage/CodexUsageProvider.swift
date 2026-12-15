import Foundation

/// Codex usage adapter. App Server commercial use may be restricted — gated as experimental.
@MainActor
final class CodexUsageProvider: UsageProvider {
    let providerID: UsageProviderID = .codex
    private let keychain: KeychainStore
    private let experimentalFlagAccount = "codex.experimental.enabled"

    init(keychain: KeychainStore) {
        self.keychain = keychain
    }

    var experimentalEnabled: Bool {
        keychain.getOptional(account: experimentalFlagAccount) == "1"
    }

    func setExperimentalEnabled(_ on: Bool) throws {
        try keychain.set(on ? "1" : "0", account: experimentalFlagAccount)
    }

    func connectionStatus() async -> ProviderConnectionStatus {
        if !experimentalEnabled { return .needsConfig }
        return .unsupported
    }

    func refreshUsage() async throws -> UsageSnapshot {
        UsageSnapshot(
            provider: .codex,
            accountLabel: nil,
            planLabel: nil,
            windows: [],
            refreshedAt: Date(),
            sourceKind: .unavailable,
            freshness: .unavailable,
            statusMessage: experimentalEnabled
                ? "Codex App Server adapter is experimental and not enabled for commercial builds. Unavailable."
                : "Enable experimental Codex flag in Settings after reviewing OpenAI App Server terms."
        )
    }

    func disconnect() async throws {
        try keychain.delete(account: experimentalFlagAccount)
    }
}
