import Foundation
import AppKit
import Combine

enum MusicSource: String {
    case spotify = "Spotify", music = "Music"
    var bundleID: String { self == .spotify ? "com.spotify.client" : "com.apple.Music" }
}

struct NowTrack: Equatable {
    let source: MusicSource
    let id: String
    let title: String
    let artist: String
    let album: String
    let duration: TimeInterval
}

struct LyricLine: Equatable { let time: TimeInterval; let text: String }

enum LyricsState: Equatable {
    case loading
    case synced([LyricLine])
    case plain(String)
    /// The source answered: this song has no lyrics.
    case unavailable
    /// The source couldn't be reached: the lyrics section is removed instead of showing an error.
    case hidden
}

/// What is playing in Spotify or Apple Music, via each app's own scripting interface (the only supported route:
/// the system Now Playing API is closed to third-party apps on current macOS). Nothing is queried for an app that
/// isn't already running, so BOO never launches Spotify or Music.
@MainActor
final class NowPlayingService: ObservableObject {
    @Published private(set) var track: NowTrack?
    @Published private(set) var isPlaying = false
    @Published private(set) var artwork: NSImage?
    @Published private(set) var lyrics: LyricsState = .hidden
    /// Collapsed notch shows the music pill: while playing, and for a minute after pausing so it can be resumed.
    @Published private(set) var showInCollapsed = false

    private let preferences: AppPreferences
    private var timer: Timer?
    private var polling = false
    private var basePosition: TimeInterval = 0
    private var baseDate = Date()
    private var lastPlayingAt = Date.distantPast
    private var detailTask: Task<Void, Never>?
    private var cancellable: AnyCancellable?

    init(preferences: AppPreferences) {
        self.preferences = preferences
        cancellable = preferences.$musicEnabled.sink { [weak self] on in
            // Published fires before the stored value changes; the argument is the truth.
            Task { @MainActor in on ? self?.start() : self?.stop() }
        }
    }

    func position(at date: Date = Date()) -> TimeInterval {
        let p = basePosition + (isPlaying ? date.timeIntervalSince(baseDate) : 0)
        return min(max(0, p), track?.duration ?? p)
    }

    // MARK: Polling

    private var idleTicks = 0

    private func start() {
        guard timer == nil else { return }
        poll()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in Task { @MainActor in self?.poll() } }
    }

    private func stop() {
        timer?.invalidate(); timer = nil
        detailTask?.cancel()
        track = nil; isPlaying = false; artwork = nil; showInCollapsed = false; lyrics = .hidden
    }

    private func poll() {
        guard !polling else { return }
        // Nothing playing and nothing on screen: look every 3rd second instead of every second.
        if !isPlaying, !showInCollapsed { idleTicks += 1; if idleTicks % 3 != 0 { return } }
        polling = true
        Task {
            let found = await Task.detached { Self.query() }.value
            polling = false
            guard preferences.musicEnabled else { return }
            apply(found)
        }
    }

    private func apply(_ found: (NowTrack, Bool, TimeInterval)?) {
        guard let (t, playing, pos) = found else {
            if track != nil { track = nil; artwork = nil; lyrics = .hidden; detailTask?.cancel() }
            isPlaying = false; showInCollapsed = false
            return
        }
        if t != track {
            track = t
            loadDetails(for: t)
        }
        if playing { lastPlayingAt = Date() }
        if isPlaying != playing { isPlaying = playing }
        basePosition = pos; baseDate = Date()
        let show = playing || Date().timeIntervalSince(lastPlayingAt) < 5
        if showInCollapsed != show { showInCollapsed = show }
    }

    // MARK: Controls

    func togglePlayPause() { isPlaying.toggle(); baseDate = Date(); lastPlayingAt = Date(); command("playpause") }
    /// Jumps to a point in the song (both Spotify and Music accept a position in whole seconds).
    func seek(to seconds: TimeInterval) {
        let t = min(max(0, seconds), track?.duration ?? seconds)
        basePosition = t; baseDate = Date()
        command("set player position to \(Int(t))")
    }
    func next() { command("next track") }
    func previous() { command("previous track") }

    private func command(_ verb: String) {
        guard let source = track?.source else { return }
        Task.detached {
            _ = Self.run("tell application \"\(source.rawValue)\" to \(verb)")
            await MainActor.run { self.poll() }
        }
    }

    // MARK: AppleScript

    private nonisolated static let scriptLock = NSLock()

    /// NSAppleScript is not thread-safe, so every script runs one at a time.
    private nonisolated static func run(_ source: String) -> NSAppleEventDescriptor? {
        scriptLock.lock(); defer { scriptLock.unlock() }
        var err: NSDictionary?
        return NSAppleScript(source: source)?.executeAndReturnError(&err)
    }

    private nonisolated static func query() -> (NowTrack, Bool, TimeInterval)? {
        var paused: (NowTrack, Bool, TimeInterval)?
        for source in [MusicSource.spotify, .music] {
            guard !NSRunningApplication.runningApplications(withBundleIdentifier: source.bundleID).isEmpty else { continue }
            let idExpr = source == .spotify ? "id of t" : "(database ID of t as text)"
            let durExpr = source == .spotify ? "(duration of t / 1000)" : "duration of t"
            let script = """
            tell application "\(source.rawValue)"
                if player state is stopped then return ""
                set t to current track
                return (player state as text) & tab & (name of t) & tab & (artist of t) & tab & (album of t) & tab & (\(durExpr) as integer) & tab & (player position as integer) & tab & \(idExpr)
            end tell
            """
            guard let s = run(script)?.stringValue else { continue }
            let f = s.components(separatedBy: "\t")
            guard f.count >= 7, let dur = Double(f[4]), let pos = Double(f[5]) else { continue }
            let t = NowTrack(source: source, id: f[6], title: f[1], artist: f[2], album: f[3], duration: dur)
            if f[0] == "playing" { return (t, true, pos) }
            if paused == nil { paused = (t, false, pos) }
        }
        return paused
    }

    // MARK: Artwork and lyrics

    private func loadDetails(for t: NowTrack) {
        detailTask?.cancel()
        artwork = nil
        lyrics = .loading
        detailTask = Task {
            async let art = Self.fetchArtwork(for: t)
            async let words = Self.fetchLyrics(for: t)
            let (a, l) = await (art, words)
            guard !Task.isCancelled, track == t else { return }
            artwork = a
            lyrics = l
        }
    }

    private nonisolated static func fetchArtwork(for t: NowTrack) async -> NSImage? {
        switch t.source {
        case .spotify:
            guard let url = run("tell application \"Spotify\" to artwork url of current track")?.stringValue.flatMap(URL.init(string:)),
                  let (d, _) = try? await URLSession.shared.data(from: url) else { return nil }
            return NSImage(data: d)
        case .music:
            guard let d = run("tell application \"Music\" to data of artwork 1 of current track")?.data else { return nil }
            return NSImage(data: d) ?? NSImage(data: d.dropFirst(4)) // the descriptor may carry a 4-byte type tag
        }
    }

    /// LRCLIB is a free lyrics database that needs no account. It receives the song, artist and length, nothing else.
    private nonisolated static func fetchLyrics(for t: NowTrack) async -> LyricsState {
        var c = URLComponents(string: "https://lrclib.net/api/get")!
        c.queryItems = [.init(name: "track_name", value: t.title), .init(name: "artist_name", value: t.artist),
                        .init(name: "album_name", value: t.album), .init(name: "duration", value: String(Int(t.duration)))]
        var req = URLRequest(url: c.url!)
        req.timeoutInterval = 10
        req.setValue("BOO notch companion", forHTTPHeaderField: "User-Agent")
        guard let (data, resp) = try? await URLSession.shared.data(for: req), let code = (resp as? HTTPURLResponse)?.statusCode else { return .hidden }
        if code == 404 { return .unavailable }
        guard code == 200, let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return .hidden }
        return parseLyrics(obj)
    }

    nonisolated static func parseLyrics(_ obj: [String: Any]) -> LyricsState {
        if let lrc = obj["syncedLyrics"] as? String {
            let lines = parseLRC(lrc)
            if !lines.isEmpty { return .synced(lines) }
        }
        if let plain = (obj["plainLyrics"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !plain.isEmpty { return .plain(plain) }
        return .unavailable
    }

    /// `[mm:ss.xx] words`; a line may carry several stamps. Tags like `[ar:…]` don't match and are skipped.
    nonisolated static func parseLRC(_ lrc: String) -> [LyricLine] {
        guard let stamp = try? NSRegularExpression(pattern: #"\[(\d+):(\d+(?:\.\d+)?)\]"#) else { return [] }
        var out: [LyricLine] = []
        for line in lrc.split(whereSeparator: \.isNewline).map(String.init) {
            let ns = line as NSString
            let matches = stamp.matches(in: line, range: NSRange(location: 0, length: ns.length))
            guard let last = matches.last else { continue }
            let text = ns.substring(from: last.range.upperBound).trimmingCharacters(in: .whitespaces)
            for m in matches {
                let t = Double(ns.substring(with: m.range(at: 1)))! * 60 + Double(ns.substring(with: m.range(at: 2)))!
                out.append(LyricLine(time: t, text: text))
            }
        }
        return out.sorted { $0.time < $1.time }
    }
}
