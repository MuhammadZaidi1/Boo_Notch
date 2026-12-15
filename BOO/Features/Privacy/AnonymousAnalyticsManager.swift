import Foundation
import Combine

/// Opt-in aggregate analytics. Non-functional until an endpoint + privacy policy are configured.
@MainActor
final class AnonymousAnalyticsManager: ObservableObject {
    @Published private(set) var isConfigured = false
    private let endpointKey = "boo.analytics.endpoint"

    init() {
        isConfigured = UserDefaults.standard.string(forKey: endpointKey)?.isEmpty == false
    }

    func track(event: String, payload: [String: String] = [:]) {
        guard isConfigured else { return }
        // Refuse user-generated content keys
        let banned = ["title", "notes", "url", "prompt", "code", "meeting", "reminder", "credential", "token"]
        for key in payload.keys {
            if banned.contains(where: { key.lowercased().contains($0) }) { return }
        }
        // No-op send until endpoint exists
    }
}
