import SwiftUI

/// Expanded player: artwork, title, artist, progress and controls on the left, lyrics on the right.
/// When lyrics can't be fetched at all, that section and its divider disappear and the player takes the whole width.
struct MusicPlayerView: View {
    @EnvironmentObject var music: NowPlayingService

    var body: some View {
        HStack(spacing: 0) {
            player.frame(maxWidth: .infinity)
            if music.track != nil, music.lyrics != .hidden {
                Rectangle().fill(BOOTheme.panelBorder).frame(width: 1).padding(.vertical, 14)
                LyricsView().frame(maxWidth: .infinity).padding(.leading, 20)
            }
        }
        .padding(.horizontal, 8)
    }

    @ViewBuilder private var player: some View {
        if let t = music.track {
            HStack(spacing: 20) {
                ArtworkView(image: music.artwork, source: t.source, size: 190, radius: 20)
                VStack(spacing: 6) {
                    Text(t.title).font(.system(size: 19, weight: .bold)).foregroundStyle(BOOTheme.primaryText).lineLimit(2).multilineTextAlignment(.center)
                    Text(t.artist).font(.system(size: 15, weight: .medium)).foregroundStyle(BOOTheme.warning).lineLimit(1)
                    Spacer(minLength: 6)
                    ProgressRow(duration: t.duration)
                    controls
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .padding(.horizontal, 14)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "music.note").font(.system(size: 30)).foregroundStyle(BOOTheme.secondaryText)
                Text("Nothing playing").font(.system(size: 14, weight: .semibold)).foregroundStyle(BOOTheme.primaryText)
                Text("Play a song in Spotify or Music.").font(.system(size: 12)).foregroundStyle(BOOTheme.secondaryText)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var controls: some View {
        HStack(spacing: 30) {
            Button { music.previous() } label: { Image(systemName: "backward.fill").font(.system(size: 20)) }
            Button { music.togglePlayPause() } label: { Image(systemName: music.isPlaying ? "pause.fill" : "play.fill").font(.system(size: 30)).frame(width: 36) }
            Button { music.next() } label: { Image(systemName: "forward.fill").font(.system(size: 20)) }
        }
        .buttonStyle(.plain)
        .foregroundStyle(BOOTheme.primaryText)
    }
}

struct ArtworkView: View {
    let image: NSImage?
    let source: MusicSource
    let size: CGFloat
    let radius: CGFloat

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image).resizable().scaledToFill()
            } else {
                LinearGradient(colors: [BOOTheme.warning.opacity(0.7), BOOTheme.focusCard], startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: "speaker.wave.2").font(.system(size: size * 0.3)).foregroundStyle(.white.opacity(0.35))
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .overlay(alignment: .bottomTrailing) {
            if size > 60 {
                Image(systemName: source == .spotify ? "waveform" : "music.note")
                    .font(.system(size: 11, weight: .bold)).foregroundStyle(.black)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(source == .spotify ? Color(red: 0.12, green: 0.84, blue: 0.38) : Color(red: 0.98, green: 0.36, blue: 0.5)))
                    .offset(x: 6, y: 6)
            }
        }
    }
}

private struct ProgressRow: View {
    @EnvironmentObject var music: NowPlayingService
    let duration: TimeInterval
    /// Fraction under the pointer while scrubbing; the bar follows the pointer, and the song jumps on release.
    @State private var scrub: Double?

    var body: some View {
        // The bar moves about a pixel a second, so 4 updates a second look continuous; paused songs don't tick at all.
        TimelineView(.animation(minimumInterval: 0.25, paused: !music.isPlaying)) { ctx in
            let pos = music.position(at: ctx.date)
            let fraction = scrub ?? (duration > 0 ? pos / duration : 0)
            VStack(spacing: 4) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.12))
                        Capsule().fill(BOOTheme.warning).frame(width: geo.size.width * fraction)
                    }
                    .frame(height: 5)
                    .frame(maxHeight: .infinity) // a taller hit area than the 5pt bar
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { scrub = min(max(0, $0.location.x / max(1, geo.size.width)), 1) }
                        .onEnded {
                            let f = min(max(0, $0.location.x / max(1, geo.size.width)), 1)
                            music.seek(to: f * duration)
                            scrub = nil
                        })
                }
                .frame(height: 18)
                HStack {
                    Text(Self.format(scrub.map { $0 * duration } ?? pos)); Spacer(); Text(Self.format(duration))
                }
                .font(.system(size: 11, design: .monospaced)).foregroundStyle(BOOTheme.secondaryText)
            }
        }
    }

    static func format(_ s: TimeInterval) -> String { String(format: "%d:%02d", Int(s) / 60, Int(s) % 60) }
}

private struct LyricsView: View {
    @EnvironmentObject var music: NowPlayingService

    var body: some View {
        switch music.lyrics {
        case .loading:
            ProgressView().controlSize(.small).frame(maxWidth: .infinity, maxHeight: .infinity)
        case .unavailable, .hidden:
            Text("Lyrics not available").font(.system(size: 14, weight: .medium)).foregroundStyle(BOOTheme.secondaryText)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .plain(let text):
            VStack(alignment: .leading, spacing: 6) {
                // Only untimed lyrics exist for this recording, so they can't follow the song; say so instead of looking stuck.
                Label("Not timed for this version", systemImage: "clock.badge.xmark")
                    .font(.system(size: 11, weight: .medium)).foregroundStyle(BOOTheme.secondaryText)
                ScrollView(showsIndicators: false) {
                    Text(text).font(.system(size: 14, weight: .medium)).foregroundStyle(BOOTheme.primaryText.opacity(0.85))
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8)
                }
            }
        case .synced(let lines):
            SyncedLyricsView(lines: lines)
        }
    }
}

/// Lines highlight on time: a task sleeps until the next line starts instead of redrawing the whole list on a timer.
/// It exists only while the open notch shows the music tab, and stops while the song is paused.
private struct SyncedLyricsView: View {
    @EnvironmentObject var music: NowPlayingService
    let lines: [LyricLine]
    @State private var current: Int?
    /// Seconds a line lights up before its timestamp. 0: early highlights read as lyrics running ahead of the song.
    private static let lead = 0.0

    private struct Key: Equatable { let playing: Bool; let lines: [LyricLine] }

    private func index(at t: TimeInterval) -> Int? { lines.lastIndex { $0.time <= t + Self.lead } }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(lines.indices, id: \.self) { i in
                        Text(lines[i].text.isEmpty ? "♪" : lines[i].text)
                            .font(.system(size: i == current ? 17 : 14, weight: i == current ? .bold : .medium))
                            .foregroundStyle(i == current ? BOOTheme.primaryText : BOOTheme.secondaryText.opacity(0.8))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id(i)
                    }
                }
                .padding(.vertical, 60)
            }
            .onAppear {
                // Open on the line being sung, not at the top of the song.
                current = index(at: music.position())
                if let c = current { DispatchQueue.main.async { proxy.scrollTo(c, anchor: .center) } }
            }
            .onChange(of: current) { _, new in
                if let new { withAnimation(.easeInOut(duration: 0.3)) { proxy.scrollTo(new, anchor: .center) } }
            }
        }
        .task(id: Key(playing: music.isPlaying, lines: lines)) {
            repeat {
                let now = music.position()
                let i = index(at: now)
                if i != current { current = i }
                guard music.isPlaying else { return }
                // Wake when the next line starts; never sleep past 0.5 s, so a seek is caught quickly.
                let untilNext = lines.first { $0.time > now + Self.lead }.map { $0.time - Self.lead - now } ?? 0.5
                try? await Task.sleep(for: .seconds(min(max(untilNext, 0.02), 0.5)))
            } while !Task.isCancelled
        }
    }
}

/// Closed-notch music pill: artwork on the left, live waves on the right. Hovering the waves turns them into
/// a play/pause button (and keeps the notch from opening while the pointer is on it).
struct CollapsedMusicView: View {
    @EnvironmentObject var music: NowPlayingService
    @EnvironmentObject var container: DependencyContainer
    @State private var hovering = false

    var body: some View {
        HStack {
            if let t = music.track { ArtworkView(image: music.artwork, source: t.source, size: 22, radius: 6) }
            Spacer(minLength: 0)
            Button { music.togglePlayPause() } label: {
                Group {
                    if hovering {
                        Image(systemName: music.isPlaying ? "pause.fill" : "play.fill").font(.system(size: 13)).foregroundStyle(.white)
                    } else {
                        WavesView(active: music.isPlaying)
                    }
                }
                .frame(width: 22, height: 24)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { h in
                hovering = h
                container.notchWindowController.suppressHoverExpand = h
            }
        }
        .padding(.horizontal, 13) // keep the icons off the rounded outer ends
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(NotchBlobBackground(bottomRadius: 14))
    }
}

/// Four bars that bounce while music plays. Core Animation runs them on the render server, so a playing song costs
/// the app no per-frame SwiftUI updates or window layout (a SwiftUI timeline here re-laid-out the whole notch 20×/s).
struct WavesView: NSViewRepresentable {
    let active: Bool
    func makeNSView(context: Context) -> WavesNSView { WavesNSView() }
    func updateNSView(_ view: WavesNSView, context: Context) { view.active = active }
}

final class WavesNSView: NSView {
    private static let barWidth: CGFloat = 2.5, gap: CGFloat = 2.5, maxHeight: CGFloat = 16, restHeight: CGFloat = 4
    private let bars: [CALayer] = (0..<4).map { _ in
        let b = CALayer()
        b.backgroundColor = NSColor(red: 0.8, green: 0.66, blue: 0.7, alpha: 1).cgColor
        b.cornerRadius = WavesNSView.barWidth / 2
        return b
    }
    var active = false { didSet { if active != oldValue { applyAnimation() } } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        bars.forEach { layer?.addSublayer($0) }
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layout() {
        super.layout()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        let total = 4 * Self.barWidth + 3 * Self.gap
        for (i, b) in bars.enumerated() {
            b.bounds = CGRect(x: 0, y: 0, width: Self.barWidth, height: Self.maxHeight)
            b.position = CGPoint(x: (bounds.width - total) / 2 + CGFloat(i) * (Self.barWidth + Self.gap) + Self.barWidth / 2, y: bounds.midY)
        }
        CATransaction.commit()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        applyAnimation()
    }

    /// Same motion as before: height 5 + 11·|sin(4t + 1.3i)|, one |sin| period every π/4 s, each bar phase-shifted.
    private func applyAnimation() {
        CATransaction.begin(); CATransaction.setDisableActions(true)
        let period = Double.pi / 4, steps = 24
        let values = (0...steps).map { k in (5 + 11 * abs(sin(Double(k) / Double(steps) * .pi))) / Double(Self.maxHeight) }
        for (i, b) in bars.enumerated() {
            b.removeAnimation(forKey: "wave")
            b.transform = CATransform3DMakeScale(1, active ? 5 / Self.maxHeight : Self.restHeight / Self.maxHeight, 1)
            guard active, window != nil else { continue }
            let a = CAKeyframeAnimation(keyPath: "transform.scale.y")
            a.values = values
            a.duration = period
            a.calculationMode = .cubic
            a.repeatCount = .infinity
            a.timeOffset = (Double(i) * 1.3 / 4).truncatingRemainder(dividingBy: period)
            a.preferredFrameRateRange = CAFrameRateRange(minimum: 24, maximum: 30, preferred: 30) // smooth, but never pins a ProMotion display at 120 Hz
            b.add(a, forKey: "wave")
        }
        CATransaction.commit()
    }
}
