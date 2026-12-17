import Foundation
import AppKit

/// Cursor has no supported personal usage API (only a team Admin API and the web dashboard), and BOO won't read
/// Cursor's stored session or call private endpoints. Connecting therefore means signing in with Cursor's own CLI;
/// usage itself stays "unavailable" and the dashboard is one click away.
@MainActor
final class CursorUsageProvider: UsageProvider {
    let providerID: UsageProviderID = .cursor

    let connection = CLIConnection(
        cliName: "cursor-agent", loginArgs: ["login"], banner: "Signing in to Cursor for BOO…",
        signedIn: { cli in
            guard let r = CLITools.run(cli, ["status"]) else { return false }
            let text = String(decoding: r.out, as: UTF8.self).lowercased()
            return !text.contains("not logged in") && text.contains("logged in")
        })

    func connectionStatus() async -> ProviderConnectionStatus {
        await connection.check()
        return connection.state == .connected ? .connected : .needsConfig
    }

    /// Only stops BOO's use of the connection; the Cursor sign-in is left alone.
    func disconnect() async throws { connection.reset() }

    func openOfficialUsagePage() {
        NSWorkspace.shared.open(URL(string: "https://cursor.com/dashboard")!)
    }

    func refreshUsage() async throws -> UsageSnapshot {
        UsageSnapshot(provider: .cursor, accountLabel: nil, planLabel: nil, windows: [], refreshedAt: Date(), sourceKind: .unavailable, freshness: .unavailable, statusMessage: nil)
    }
}
