import SwiftUI

struct ProviderSettingsView: View {
    @EnvironmentObject var usage: UsageAggregator
    @EnvironmentObject var preferences: AppPreferences
    @State private var claudeError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Provider Accounts").font(.largeTitle.bold())
            Text("Turn a provider on to show its usage meters when you right-click the BOO menu bar icon. BOO uses no API keys and stores no credentials; it never shows a number the provider didn’t report.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)

            providerCard(.claude, isOn: $preferences.showClaudeMeter) {
                if usage.claude.isHookInstalled() {
                    Button("Turn off Claude usage") {
                        Task { try? await usage.claude.disconnect(); await usage.refreshAll() }
                    }
                } else {
                    Button("Turn on Claude usage") {
                        do { try usage.claude.installHook(); claudeError = nil } catch { claudeError = error.localizedDescription }
                        Task { await usage.refreshAll() }
                    }
                    Text("Adds a status-line script to ~/.claude/settings.json (a backup is kept). Claude Code then shares your 5-hour and weekly subscription limits with BOO after each reply. Requires a Pro/Max plan.")
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                if let claudeError { Text(claudeError).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true) }
            }

            providerCard(.cursor, isOn: $preferences.showCursorMeter) {
                Button("Open Cursor dashboard") { usage.cursor.openOfficialUsagePage() }
            }

            providerCard(.codex, isOn: $preferences.showCodexMeter) {
                Text("Reads the limits Codex records locally in ~/.codex/sessions, so values update whenever you use Codex.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }

            Button("Refresh now") { Task { await usage.refreshAll() } }
        }
        .task { await usage.refreshAll() }
    }

    private func providerCard<Content: View>(_ id: UsageProviderID, isOn: Binding<Bool>, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Show \(id.displayName) usage in the menu bar", isOn: isOn)
                .onChange(of: isOn.wrappedValue) { _, _ in Task { await usage.refreshAll() } }
            if let snap = usage.snapshots[id] { UsageSectionView(snap: snap) }
            content()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.08)))
    }
}
