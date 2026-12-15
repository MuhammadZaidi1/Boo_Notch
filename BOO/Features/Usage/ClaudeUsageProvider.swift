import Foundation

@MainActor
final class ClaudeUsageProvider: UsageProvider {
    let providerID: UsageProviderID = .claude
    private let keychain: KeychainStore
    private let adminKeyAccount = "claude.admin.apiKey"

    init(keychain: KeychainStore) {
        self.keychain = keychain
    }

    func connectionStatus() async -> ProviderConnectionStatus {
        keychain.getOptional(account: adminKeyAccount) != nil ? .connected : .disconnected
    }

    func setAdminAPIKey(_ key: String) throws {
        try keychain.set(key, account: adminKeyAccount)
    }

    func refreshUsage() async throws -> UsageSnapshot {
        guard keychain.getOptional(account: adminKeyAccount) != nil else {
            return UsageSnapshot(
                provider: .claude,
                accountLabel: nil,
                planLabel: nil,
                windows: [],
                refreshedAt: Date(),
                sourceKind: .unavailable,
                freshness: .unavailable,
                statusMessage: "Personal Claude subscription quota API is not available. Org Admin Analytics API key optional."
            )
        }
        // Org analytics would be called here; without network schema we return honest connected/unavailable remaining.
        return UsageSnapshot(
            provider: .claude,
            accountLabel: "Org admin",
            planLabel: "Analytics API",
            windows: [
                UsageWindow(
                    name: "Organization",
                    usedPercent: nil,
                    remainingPercent: nil,
                    usedAmount: nil,
                    limitAmount: nil,
                    unitLabel: nil,
                    resetsAt: nil
                )
            ],
            refreshedAt: Date(),
            sourceKind: .unavailable,
            freshness: .unavailable,
            statusMessage: "Connected for org analytics; plan remaining not fabricated."
        )
    }

    func disconnect() async throws {
        try keychain.delete(account: adminKeyAccount)
    }
}
