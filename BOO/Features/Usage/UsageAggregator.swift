import Foundation
import Combine
import AppKit

/// Normalised usage for every provider. All sources are local files, so refreshing makes no network requests.
@MainActor
final class UsageAggregator: ObservableObject {
    let codex = CodexUsageProvider()
    let claude = ClaudeUsageProvider()
    let cursor = CursorUsageProvider()
    private let preferences: AppPreferences
    private var timer: Timer?
    private var lastRefresh = Date.distantPast
    private var activeObserver: Any?

    @Published private(set) var snapshots: [UsageProviderID: UsageSnapshot] = [:]

    init(preferences: AppPreferences) {
        self.preferences = preferences
        timer = Timer.scheduledTimer(withTimeInterval: 120, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.refreshAll() }
        }
        activeObserver = NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                guard let self, Date().timeIntervalSince(self.lastRefresh) > 20 else { return }
                await self.refreshAll()
            }
        }
    }

    func refreshAll() async {
        lastRefresh = Date()
        for provider in [codex as UsageProvider, claude as UsageProvider, cursor as UsageProvider] {
            // A failed refresh keeps the last good snapshot instead of blanking the meter.
            if let snap = try? await provider.refreshUsage() { snapshots[provider.providerID] = snap }
        }
    }

    func isEnabled(_ id: UsageProviderID) -> Bool {
        switch id {
        case .codex: return preferences.showCodexMeter
        case .claude: return preferences.showClaudeMeter
        case .cursor: return preferences.showCursorMeter
        }
    }

    /// Only providers switched on in Settings, in a stable order.
    func visibleSnapshots() -> [UsageSnapshot] {
        [UsageProviderID.claude, .cursor, .codex].filter(isEnabled).compactMap { snapshots[$0] }
    }
}
