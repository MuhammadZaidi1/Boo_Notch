import SwiftUI
import UniformTypeIdentifiers

struct ProviderSettingsView: View {
    @EnvironmentObject var usage: UsageAggregator
    @EnvironmentObject var preferences: AppPreferences
    @State private var claudeKey = ""
    @State private var showImporter = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Provider Accounts").font(.largeTitle.bold())
            Text("Meters never invent percentages. Subscription quota, API spend, token counts, and local estimates are distinct.")
                .foregroundStyle(.secondary)

            providerCard(.codex) {
                Toggle("Show in notch", isOn: $preferences.showCodexMeter)
                Text(usage.snapshots[.codex]?.statusMessage ?? "Not refreshed")
                    .font(.caption)
                Button("Enable experimental Codex flag") {
                    try? usage.codex.setExperimentalEnabled(true)
                    Task { await usage.refreshAll() }
                }
            }

            providerCard(.claude) {
                Toggle("Show in notch", isOn: $preferences.showClaudeMeter)
                SecureField("Org Admin API key (optional)", text: $claudeKey)
                Button("Save key") {
                    try? usage.claude.setAdminAPIKey(claudeKey)
                    Task { await usage.refreshAll() }
                }
                Button("Disconnect") {
                    Task { try? await usage.claude.disconnect(); await usage.refreshAll() }
                }
            }

            providerCard(.cursor) {
                Toggle("Show in notch", isOn: $preferences.showCursorMeter)
                Button("Import usage CSV") { showImporter = true }
                Button("Open Cursor usage page") { usage.cursor.openOfficialUsagePage() }
                Button("Disconnect") {
                    Task { try? await usage.cursor.disconnect(); await usage.refreshAll() }
                }
                Text(usage.snapshots[.cursor]?.statusMessage ?? "")
                    .font(.caption)
            }

            Picker("Collapsed emphasis", selection: $preferences.primaryUsageProvider) {
                Text("Codex").tag("codex")
                Text("Claude").tag("claude")
                Text("Cursor").tag("cursor")
            }
            Button("Refresh all") { Task { await usage.refreshAll() } }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.commaSeparatedText, .plainText]) { result in
            if case .success(let url) = result {
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                try? usage.cursor.importCSV(url: url)
                Task { await usage.refreshAll() }
            }
        }
    }

    private func providerCard<Content: View>(_ id: UsageProviderID, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(id.displayName).font(.title3.bold())
            content()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.08)))
    }
}
