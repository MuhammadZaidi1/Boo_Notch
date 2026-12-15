import Foundation
import Combine

@MainActor
final class UsageAggregator: ObservableObject {
    let codex: CodexUsageProvider
    let claude: ClaudeUsageProvider
    let cursor: CursorUsageProvider
    private let preferences: AppPreferences

    @Published private(set) var snapshots: [UsageProviderID: UsageSnapshot] = [:]

    init(keychain: KeychainStore, preferences: AppPreferences) {
        self.preferences = preferences
        self.codex = CodexUsageProvider(keychain: keychain)
        self.claude = ClaudeUsageProvider(keychain: keychain)
        self.cursor = CursorUsageProvider(keychain: keychain)
    }

    func refreshAll() async {
        for provider in [codex as UsageProvider, claude as UsageProvider, cursor as UsageProvider] {
            if let snap = try? await provider.refreshUsage() {
                snapshots[provider.providerID] = snap
            }
        }
        objectWillChange.send()
    }

    func visibleSnapshots() -> [UsageSnapshot] {
        var result: [UsageSnapshot] = []
        if preferences.showCodexMeter, let s = snapshots[.codex] { result.append(s) }
        if preferences.showClaudeMeter, let s = snapshots[.claude] { result.append(s) }
        if preferences.showCursorMeter, let s = snapshots[.cursor] { result.append(s) }
        return result
    }
}
