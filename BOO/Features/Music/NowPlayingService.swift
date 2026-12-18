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
    /// After a click the player takes a moment to catch up; until then polls must not undo what the user just did.
    private var holdPlayingUntil = Date.distantPast
    private var holdSeekUntil = Date.distantPast
    private var commandsInFlight = 0

    private var playerObservers: [NSObjectProtocol] = []

    private func start() {
        guard timer == nil else { return }
        poll(force: true)
        // Both players announce play, pause and track changes; those drive updates, so the poll below is only a
        // fallback for what they don't announce (a seek made in the player itself). Position is extrapolated locally.
        let center = DistributedNotificationCenter.default()
        playerObservers = ["com.spotify.client.PlaybackStateChanged", "com.apple.Music.playerInfo"].map {
            center.addObserver(forName: Notification.Name($0), object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.poll(force: true) }
            }
        }
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.poll() } }
        t.tolerance = 0.3
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func stop() {
        timer?.invalidate(); timer = nil
        playerObservers.forEach(DistributedNotificationCenter.default().removeObserver)
        playerObservers = []
        detailTask?.cancel()
        track = nil; isPlaying = false; artwork = nil; showInCollapsed = false; lyrics = .hidden
    }

    private func poll(force: Bool = false) {
        guard !polling, commandsInFlight == 0 else { return }
        // The 1 s tick only matters while the paused pill is counting down to hiding. Otherwise the player
        // notifications carry changes: check every 5th second while playing, every 10th when nothing is.
        if !force, !showInCollapsed || isPlaying {
            idleTicks += 1
            if idleTicks % (isPlaying ? 5 : 10) != 0 { return }
        }
        polling = true
        Task {
            let found = await Task.detached { Self.query() }.value
            polling = false
            guard preferences.musicEnabled else { return }
            apply(found)
        }
    }

    private func apply(_ found: (NowTrack, Bool, TimeInterval, Date)?) {
        guard let (t, playing, pos, readAt) = found else {
            if track != nil { track = nil; artwork = nil; lyrics = .hidden; detailTask?.cancel() }
            isPlaying = false; showInCollapsed = false
            return
        }
        if t != track {
            track = t
            loadDetails(for: t)
            holdSeekUntil = .distantPast
        }
        var nowPlaying = playing
        if Date() < holdPlayingUntil {
            if nowPlaying == isPlaying { holdPlayingUntil = .distantPast } // the player caught up
            else { nowPlaying = isPlaying } // stale answer from before the click
        }
        if nowPlaying { lastPlayingAt = Date() }
        if isPlaying != nowPlaying { isPlaying = nowPlaying }
        // Anchor at the moment the player reported the position, not when the answer got back here (that lag put lyrics behind).
        if Date() >= holdSeekUntil, Date() >= holdPlayingUntil { basePosition = pos; baseDate = readAt }
        let show = nowPlaying || Date().timeIntervalSince(lastPlayingAt) < 5
        if showInCollapsed != show { showInCollapsed = show }
    }

    // MARK: Controls

    func togglePlayPause() {
        basePosition = position() // freeze where we are, or pausing would jump the bar back to the last poll
        isPlaying.toggle(); baseDate = Date(); lastPlayingAt = Date()
        holdPlayingUntil = Date().addingTimeInterval(1.5)
        command("playpause")
    }
    /// Jumps to a point in the song (both Spotify and Music accept a position in whole seconds).
    func seek(to seconds: TimeInterval) {
        let t = min(max(0, seconds), track?.duration ?? seconds).rounded(.down)
        basePosition = t; baseDate = Date() // the player only takes whole seconds; match it so lyrics don't jump after a seek
        holdSeekUntil = Date().addingTimeInterval(1.2)
        command("set player position to \(Int(t))", seekTo: Int(t))
    }
    func next() { command("next track") }
    func previous() { command("previous track") }

    private func command(_ verb: String, seekTo seconds: Int? = nil) {
        guard let source = track?.source else { return }
        commandsInFlight += 1
        Task.detached(priority: .userInitiated) {
            if let seconds { _ = Self.seek(source, to: seconds) }
            else { _ = Self.run("tell application \"\(source.rawValue)\" to \(verb)") }
            await MainActor.run {
                self.commandsInFlight -= 1
                self.pollSoon()
            }
        }
    }

    /// The player applies a command a beat later: look again shortly, not only at the next 1 s tick.
    private func pollSoon() {
        Task {
            for ms in [250, 500] {
                try? await Task.sleep(for: .milliseconds(ms))
                poll(force: true)
            }
        }
    }

    // MARK: AppleScript

    private nonisolated static let scriptLock = NSLock()

    /// NSAppleScript is not thread-safe, so every script runs one at a time.
    private nonisolated static func run(_ source: String) -> NSAppleEventDescriptor? {
        scriptLock.lock(); defer { scriptLock.unlock() }
        var err: NSDictionary?
        return compiled(source)?.executeAndReturnError(&err)
    }

    /// Compiled scripts, reused: compiling is most of a command's latency. Guarded by `scriptLock`.
    private nonisolated(unsafe) static var scripts: [String: NSAppleScript] = [:]
    private nonisolated static func compiled(_ source: String) -> NSAppleScript? {
        if let s = scripts[source] { return s }
        guard let s = NSAppleScript(source: source) else { return nil }
        scripts[source] = s
        return s
    }

    /// Jumps to a position through one compiled handler, so scrubbing never recompiles a script.
    private nonisolated static func seek(_ source: MusicSource, to seconds: Int) -> NSAppleEventDescriptor? {
        scriptLock.lock(); defer { scriptLock.unlock() }
        guard let script = compiled("on seek(n)\ntell application \"\(source.rawValue)\" to set player position to n\nend seek") else { return nil }
        let event = NSAppleEventDescriptor(eventClass: 0x61736372 /* ascr */, eventID: 0x70736272 /* psbr */,
                                           targetDescriptor: NSAppleEventDescriptor.currentProcess(),
                                           returnID: -1 /* auto */, transactionID: 0 /* any */)
        event.setParam(NSAppleEventDescriptor(string: "seek"), forKeyword: 0x736E616D /* snam */)
        let args = NSAppleEventDescriptor.list()
        args.insert(NSAppleEventDescriptor(int32: Int32(seconds)), at: 1)
        event.setParam(args, forKeyword: keyDirectObject)
        var err: NSDictionary?
        return script.executeAppleEvent(event, error: &err)
    }

    /// The track, whether it plays, its position in seconds, and when that position was read.
    private nonisolated static func query() -> (NowTrack, Bool, TimeInterval, Date)? {
        var paused: (NowTrack, Bool, TimeInterval, Date)?
        for source in [MusicSource.spotify, .music] {
            guard !NSRunningApplication.runningApplications(withBundleIdentifier: source.bundleID).isEmpty else { continue }
            let idExpr = source == .spotify ? "id of t" : "(database ID of t as text)"
            let durExpr = source == .spotify ? "(duration of t / 1000)" : "duration of t"
            let script = """
            tell application "\(source.rawValue)"
                if player state is stopped then return ""
                set t to current track
                return (player state as text) & tab & (name of t) & tab & (artist of t) & tab & (album of t) & tab & (\(durExpr) as integer) & tab & ((player position * 1000) as integer) & tab & \(idExpr)
            end tell
            """
            let sent = Date()
            guard let s = run(script)?.stringValue else { continue }
            // The position was read somewhere inside the round trip: its midpoint is the best estimate.
            let readAt = sent.addingTimeInterval(Date().timeIntervalSince(sent) / 2)
            let f = s.components(separatedBy: "\t")
            guard f.count >= 7, let dur = Double(f[4]), let ms = Double(f[5]) else { continue }
            let t = NowTrack(source: source, id: f[6], title: f[1], artist: f[2], album: f[3], duration: dur)
            if f[0] == "playing" { return (t, true, ms / 1000, readAt) } // milliseconds: whole seconds were up to 0.5 s off
            if paused == nil { paused = (t, false, ms / 1000, readAt) }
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
        let found: LyricsState
        switch await lrclib("get", [("track_name", t.title), ("artist_name", t.artist), ("album_name", t.album), ("duration", String(Int(t.duration)))]) {
        case nil: return .hidden
        case let (404, _)?: found = .unavailable
        case let (200, data)?: found = ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any]).map(parseLyrics) ?? .hidden
        default: return .hidden
        }
        if case .synced = found { return found }
        // The exact entry often has no timings (covers, re-releases): look for a timed entry of the same recording.
        let base = t.title.components(separatedBy: " - ").first ?? t.title // "Song - Cover", "Song - Remastered 2011"
        guard case let (200, data)? = await lrclib("search", [("track_name", base), ("artist_name", t.artist)]),
              let results = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]],
              let lines = timedMatch(in: results, duration: t.duration) else { return found }
        return .synced(lines)
    }

    private nonisolated static func lrclib(_ path: String, _ query: [(String, String)]) async -> (Int, Data)? {
        var c = URLComponents(string: "https://lrclib.net/api/\(path)")!
        c.queryItems = query.map { URLQueryItem(name: $0.0, value: $0.1) }
        var req = URLRequest(url: c.url!)
        req.timeoutInterval = 10
        req.setValue("BOO notch companion", forHTTPHeaderField: "User-Agent")
        guard let (data, resp) = try? await URLSession.shared.data(for: req), let code = (resp as? HTTPURLResponse)?.statusCode else { return nil }
        return (code, data)
    }

    /// The first timed result for the same recording. Within 2 s of the song's length, as lrclib's own exact match:
    /// timings from a longer or shorter version (another intro, an edit) would run ahead of or behind the song.
    nonisolated static func timedMatch(in results: [[String: Any]], duration: TimeInterval) -> [LyricLine]? {
        for r in results {
            guard let d = (r["duration"] as? NSNumber)?.doubleValue, abs(d - duration) <= 2,
                  let lrc = r["syncedLyrics"] as? String else { continue }
            let lines = parseLRC(lrc)
            if !lines.isEmpty { return lines }
        }
        return nil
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
