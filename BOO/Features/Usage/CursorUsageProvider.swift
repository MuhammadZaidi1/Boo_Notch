import Foundation
import AppKit

/// Cursor has no supported personal usage API: its only documented usage endpoints are the team Admin API
/// (needs a team admin key) and the web dashboard. BOO won’t read Cursor’s stored session or call private
/// endpoints, so this reports "unavailable" honestly and links to the dashboard.
@MainActor
final class CursorUsageProvider: UsageProvider {
    let providerID: UsageProviderID = .cursor

    func connectionStatus() async -> ProviderConnectionStatus { .unsupported }
    func disconnect() async throws {}

    func openOfficialUsagePage() {
        NSWorkspace.shared.open(URL(string: "https://cursor.com/dashboard")!)
    }

    func refreshUsage() async throws -> UsageSnapshot {
        UsageSnapshot(provider: .cursor, accountLabel: nil, planLabel: nil, windows: [], refreshedAt: Date(), sourceKind: .unavailable, freshness: .unavailable,
                      statusMessage: "Cursor offers no supported personal usage API (only a team Admin API). Monthly usage and the reset date are on your Cursor dashboard.")
    }
}
