import SwiftUI

/// What the closed notch can show besides music: the companion, a running timer, or an imminent meeting.
@MainActor
enum CollapsedContent {
    /// Only a timer that has actually been started: running, in a break, or paused after it ran.
    static func showsTimer(_ t: FocusTimerEngine, _ p: AppPreferences) -> Bool {
        guard p.isOn(.focus) else { return false }
        switch t.state {
        case .runningFocus, .timedBreak: return true
        case .pausedManual: return t.displayElapsed > 0
        case .idle, .completed: return false
        }
    }

    static func timerLabel(_ t: FocusTimerEngine) -> String { t.state == .pausedManual ? "PAUSE" : t.formattedRemaining() }

    static func showsCompanion(_ p: AppPreferences, _ t: FocusTimerEngine) -> Bool { p.isOn(.companion) && (p.showCompanionCollapsed || !showsTimer(t, p)) }

    /// Width of the capsule beside the hardware notch, sized to its content.
    static func capsuleWidth(timer: FocusTimerEngine, meeting: MeetingStateCoordinator, preferences: AppPreferences) -> CGFloat {
        func text(_ s: String, _ f: NSFont) -> CGFloat { (s as NSString).size(withAttributes: [.font: f]).width }
        var w: CGFloat = 28 // horizontal padding
        var parts = 0
        if showsCompanion(preferences, timer) { w += 18; parts += 1 }
        if let m = meeting.collapsedPriorityMeeting {
            w += text(preferences.showEventTitles ? m.title : "Meeting", .monospacedSystemFont(ofSize: 10, weight: .semibold)) + 40
            parts += 2
        } else if showsTimer(timer, preferences) {
            w += text(timerLabel(timer), .monospacedSystemFont(ofSize: 13, weight: .semibold)) + 2
            parts += 1
        }
        return parts == 0 ? 0 : w + CGFloat(parts - 1) * 8
    }
}

struct CollapsedNotchView: View {
    @ObservedObject var layout: NotchState
    @EnvironmentObject var taskService: TaskService
    @EnvironmentObject var focusTimer: FocusTimerEngine
    @EnvironmentObject var companionStore: CompanionStore
    @EnvironmentObject var meeting: MeetingStateCoordinator
    @EnvironmentObject var preferences: AppPreferences
    @EnvironmentObject var music: NowPlayingService
    @AppStorage(PillTheme.storageKey) private var themeRaw = PillTheme.midnight.rawValue

    private var musicOn: Bool { preferences.musicEnabled && music.showInCollapsed }

    var body: some View {
        if layout.capsuleWidth > 0 {
            // Notch Mac: the pill sits over the hardware notch (music only); everything else is a capsule to its right.
            HStack(spacing: 6) {
                Group { if musicOn { CollapsedMusicView() } else { Color.clear } }.frame(maxWidth: .infinity)
                pillContent
                    .padding(.horizontal, 14)
                    .frame(width: layout.capsuleWidth, height: 26)
                    .background(Capsule().fill((PillTheme(rawValue: themeRaw) ?? .midnight).color))
                    .frame(maxHeight: .infinity, alignment: .center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else if musicOn {
            CollapsedMusicView()
        } else {
            Group { if !layout.notchOnly { pillContent } }
                // Fixed-width pill: content is centred and only grows as the task text needs room; it truncates at the edge.
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .background(NotchBlobBackground(bottomRadius: 14))
        }
    }

    private var pillContent: some View {
        HStack(spacing: 8) {
            if CollapsedContent.showsCompanion(preferences, focusTimer) {
                CompanionView(size: 18, blinks: false)
            }
            if let m = meeting.collapsedPriorityMeeting {
                Text(m_title(m))
                    .font(BOOTheme.pixelLabel)
                    .foregroundStyle(BOOTheme.primaryText)
                    .lineLimit(1)
                TimelineView(.periodic(from: .now, by: 10)) { ctx in
                    Text(meetingSubtitle(m, now: ctx.date))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(BOOTheme.warning)
                }
            } else if CollapsedContent.showsTimer(focusTimer, preferences) {
                Text(CollapsedContent.timerLabel(focusTimer))
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundStyle(timerColor)
            }
        }
    }

    private func m_title(_ m: CalendarEventDTO) -> String { preferences.showEventTitles ? m.title : "Meeting" }

    private var timerColor: Color {
        switch focusTimer.state {
        case .runningFocus: return BOOTheme.success
        case .pausedManual, .timedBreak: return BOOTheme.warning
        default: return BOOTheme.accent
        }
    }

    private func meetingSubtitle(_ m: CalendarEventDTO, now: Date) -> String {
        let secs = m.startAt.timeIntervalSince(now)
        return secs <= 0 ? "NOW" : "\(max(1, Int((secs / 60).rounded(.up))))m"
    }
}
