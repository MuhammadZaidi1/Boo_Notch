import SwiftUI

struct ProviderSettingsView: View {
    @EnvironmentObject var usage: UsageAggregator

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Provider Accounts").font(.largeTitle.bold())
            Text("Connect a provider to show its usage meters in the notch and the menu. BOO never sees your passwords and never shows a number the provider didn’t report.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)

            ProviderCard(id: .claude, connection: usage.claude.connection,
                         installHint: "Install Claude Code, then press Connect. Needs a Pro or Max plan.",
                         connectNote: "Signs in with Claude Code (Terminal and your browser). macOS may ask once to let BOO read that sign-in: choose Always Allow. Disconnecting only stops BOO; it does not sign you out of Claude Code.")
            ProviderCard(id: .cursor, connection: usage.cursor.connection,
                         installHint: "Install the Cursor CLI, then press Connect.",
                         connectNote: "Signs in with Cursor. Cursor doesn’t share personal usage with other apps, so open your dashboard to see it.",
                         extra: AnyView(Button("Open Cursor dashboard") { usage.cursor.openOfficialUsagePage() }))
            ProviderCard(id: .codex, connection: usage.codex.connection,
                         installHint: "Install the Codex CLI, then press Connect.",
                         connectNote: "Signs in with Codex. Usage updates whenever you use Codex. Disconnecting only stops BOO; it does not sign you out of Codex.")

            Button("Refresh now") { Task { await usage.refreshAll() } }
        }
        .task { await usage.refreshAll() }
    }
}

/// One provider: its own status and its own Connect/Disconnect. Connected means BOO is syncing it AND the provider's
/// own CLI confirms the sign-in, so the button always reflects reality.
private struct ProviderCard: View {
    let id: UsageProviderID
    @ObservedObject var connection: CLIConnection
    let installHint: String
    let connectNote: String
    var extra: AnyView? = nil
    @EnvironmentObject var usage: UsageAggregator
    @EnvironmentObject var preferences: AppPreferences
    @State private var pending = false

    private var syncing: Bool {
        switch id {
        case .claude: return preferences.showClaudeMeter
        case .cursor: return preferences.showCursorMeter
        case .codex: return preferences.showCodexMeter
        }
    }
    private var connected: Bool { syncing && connection.state == .connected }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(id.displayName).font(.headline)
                Spacer()
                statusLabel
            }
            if connected, let snap = usage.snapshots[id] { UsageSectionView(snap: snap) }
            switch connection.state {
            case .waiting:
                HStack(spacing: 8) { ProgressView().controlSize(.small); Text("Finish signing in in the Terminal window…") }
                Button("Cancel") { connection.cancel() }
            case .notInstalled:
                note(installHint)
                connectButton
            case .failed(let msg):
                Text(msg).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
                connectButton
            default:
                if connected {
                    Button("Disconnect") { Task { await usage.disconnect(id) } }
                } else {
                    connectButton
                    note(connectNote)
                }
            }
            if let extra { extra }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.08)))
        .task { await connection.check() }
        .onChange(of: connection.state) { _, new in
            guard pending else { return }
            switch new {
            case .connected: pending = false; usage.connect(id)
            case .failed, .notInstalled, .unknown: pending = false
            default: break
            }
        }
    }

    /// Already signed in: BOO starts syncing at once. Otherwise the sign-in runs, and syncing starts only when
    /// the provider's own CLI confirms it.
    private var connectButton: some View {
        Button("Connect") {
            if connection.state == .connected { usage.connect(id); return }
            pending = true
            connection.connect()
        }
    }

    private var statusLabel: some View {
        let (text, color): (String, Color) = {
            if connected { return ("Connected", .green) }
            switch connection.state {
            case .waiting: return ("Signing in…", .orange)
            case .notInstalled: return ("Not installed", .secondary)
            default: return ("Not connected", .secondary)
            }
        }()
        return Text(text).font(.caption.weight(.semibold)).foregroundStyle(color)
    }

    private func note(_ t: String) -> some View {
        Text(t).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
}
