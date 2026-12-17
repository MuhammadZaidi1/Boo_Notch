import SwiftUI

struct CollapsedNotchView: View {
    @EnvironmentObject var taskService: TaskService
    @EnvironmentObject var focusTimer: FocusTimerEngine
    @EnvironmentObject var companionStore: CompanionStore
    @EnvironmentObject var meeting: MeetingStateCoordinator
    @EnvironmentObject var preferences: AppPreferences

    var body: some View {
        HStack(spacing: 8) {
            if preferences.showCompanionCollapsed || !showsTimer {
                CompanionView(size: 18)
            }
            if let m = meeting.collapsedPriorityMeeting {
                Text(shortTitle(preferences.showEventTitles ? m.title : "Meeting"))
                    .font(BOOTheme.pixelLabel)
                    .foregroundStyle(BOOTheme.primaryText)
                    .lineLimit(1)
                TimelineView(.periodic(from: .now, by: 10)) { ctx in
                    Text(meetingSubtitle(m, now: ctx.date))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(BOOTheme.warning)
                }
            } else if showsTimer {
                Text(timerLabel)
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundStyle(timerColor)
                if let task = taskService.openTasks.first {
                    Text("·")
                        .foregroundStyle(BOOTheme.secondaryText)
                    Text(shortTitle(task.title))
                        .font(BOOTheme.pixelLabel)
                        .foregroundStyle(BOOTheme.secondaryText)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .layoutPriority(-1)
                }
            }
        }
        // Fixed-width pill: content is centred and only grows (leftwards/rightwards) as the task text
        // needs room; the text is the only flexible part and truncates at the pill edge.
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .background(NotchBlobBackground(bottomRadius: 14))
    }

    /// Only a timer that has actually been started: running, in a break, or paused after it ran.
    private var showsTimer: Bool {
        switch focusTimer.state {
        case .runningFocus, .timedBreak: return true
        case .pausedManual: return focusTimer.displayElapsed > 0
        case .idle, .completed: return false
        }
    }

    private func shortTitle(_ s: String) -> String {
        s
    }

    private var timerLabel: String {
        switch focusTimer.state {
        case .runningFocus: return focusTimer.formattedRemaining()
        case .pausedManual: return "PAUSE"
        case .timedBreak: return focusTimer.formattedRemaining()
        default: return focusTimer.formattedRemaining()
        }
    }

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
