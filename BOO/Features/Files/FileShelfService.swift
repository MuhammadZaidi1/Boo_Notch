import AppKit
import UniformTypeIdentifiers

/// Holds files dropped on the notch until they're dragged out, sent over AirDrop, or cleared.
/// Files stay where they are (nothing is copied); entries whose file disappears are dropped.
@MainActor
final class FileShelfService: NSObject, ObservableObject, NSSharingServiceDelegate {
    @Published private(set) var items: [URL] = []
    /// Kept alive while the AirDrop picker is open.
    private var sharing: NSSharingService?

    func add(_ urls: [URL]) {
        for u in urls where !items.contains(u) { items.append(u) }
    }

    func remove(_ url: URL) { items.removeAll { $0 == url } }
    func clear() { items.removeAll() }

    /// Drops that are still on disk; also prunes the shelf.
    func prune() {
        let alive = items.filter { FileManager.default.fileExists(atPath: $0.path) }
        if alive.count != items.count { items = alive }
    }

    /// Reads file URLs out of a drop, then hands them to `done` on the main actor.
    nonisolated static func fileURLs(from providers: [NSItemProvider], done: @escaping @MainActor ([URL]) -> Void) {
        let group = DispatchGroup()
        let lock = NSLock()
        var urls: [URL] = []
        for p in providers where p.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            group.enter()
            _ = p.loadObject(ofClass: URL.self) { url, _ in
                if let url { lock.lock(); urls.append(url); lock.unlock() }
                group.leave()
            }
        }
        group.notify(queue: .main) { MainActor.assumeIsolated { done(urls) } }
    }

    /// Opens the system AirDrop picker for these files. Returns false when AirDrop can't take them.
    @discardableResult
    func airDrop(_ urls: [URL]) -> Bool {
        guard !urls.isEmpty, let service = NSSharingService(named: .sendViaAirDrop), service.canPerform(withItems: urls) else {
            NSSound.beep()
            return false
        }
        service.delegate = self
        sharing = service
        NSApp.activate(ignoringOtherApps: true)
        service.perform(withItems: urls)
        return true
    }

    nonisolated func sharingService(_ sharingService: NSSharingService, didShareItems items: [Any]) { release() }
    nonisolated func sharingService(_ sharingService: NSSharingService, didFailToShareItems items: [Any], error: Error) { release() }
    private nonisolated func release() { Task { @MainActor in self.sharing = nil } }
}
