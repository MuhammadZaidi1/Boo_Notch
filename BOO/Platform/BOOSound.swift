import AppKit

/// The built-in sound choices for task, timer and break completion (macOS system sounds).
enum BOOSound {
    static let library = ["Glass", "Pop", "Ping", "Hero", "Tink", "Bottle", "Submarine", "Purr"]

    /// NSSound(named:) hands back one shared instance and play() on a playing instance does nothing,
    /// so every play uses its own copy, kept alive until it finishes.
    @MainActor private static var playing: [NSSound] = []

    @MainActor static func play(_ name: String, volume: Float = 0.6) {
        guard let sound = NSSound(named: NSSound.Name(name))?.copy() as? NSSound else { return }
        playing.removeAll { !$0.isPlaying }
        sound.volume = volume
        sound.play()
        playing.append(sound)
    }
}
