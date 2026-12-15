import Foundation
import AppKit

@MainActor
final class CursorUsageProvider: UsageProvider {
    let providerID: UsageProviderID = .cursor
    private let keychain: KeychainStore
    private let csvAccount = "cursor.usage.csv.path"
    private var lastSnapshot: UsageSnapshot?

    init(keychain: KeychainStore) {
        self.keychain = keychain
    }

    func connectionStatus() async -> ProviderConnectionStatus {
        if keychain.getOptional(account: csvAccount) != nil { return .connected }
        return .unsupported
    }

    func importCSV(url: URL) throws {
        let text = try String(contentsOf: url, encoding: .utf8)
        // Store path only; parse lightly for a local estimate
        try keychain.set(url.path, account: csvAccount)
        lastSnapshot = parseCSV(text)
    }

    func openOfficialUsagePage() {
        if let url = URL(string: "https://cursor.com/settings") {
            NSWorkspace.shared.open(url)
        }
    }

    func refreshUsage() async throws -> UsageSnapshot {
        if let path = keychain.getOptional(account: csvAccount) {
            let url = URL(fileURLWithPath: path)
            if let text = try? String(contentsOf: url, encoding: .utf8) {
                let snap = parseCSV(text)
                lastSnapshot = snap
                return snap
            }
        }
        return UsageSnapshot(
            provider: .cursor,
            accountLabel: nil,
            planLabel: nil,
            windows: [],
            refreshedAt: Date(),
            sourceKind: .unavailable,
            freshness: .unavailable,
            statusMessage: "Live usage unavailable. Import a Cursor usage CSV or open the official usage page."
        )
    }

    func disconnect() async throws {
        try keychain.delete(account: csvAccount)
        lastSnapshot = nil
    }

    private func parseCSV(_ text: String) -> UsageSnapshot {
        // Extremely defensive: do not invent limits; only count rows as local estimate.
        let lines = text.split(whereSeparator: \.isNewline).filter { !$0.isEmpty }
        let rowCount = max(0, lines.count - 1)
        return UsageSnapshot(
            provider: .cursor,
            accountLabel: "CSV import",
            planLabel: nil,
            windows: [
                UsageWindow(
                    name: "Imported rows",
                    usedPercent: nil,
                    remainingPercent: nil,
                    usedAmount: Decimal(rowCount),
                    limitAmount: nil,
                    unitLabel: "rows",
                    resetsAt: nil
                )
            ],
            refreshedAt: Date(),
            sourceKind: .localEstimate,
            freshness: .fresh,
            statusMessage: "Local CSV estimate — not subscription quota."
        )
    }
}
