import SwiftUI

struct CollapsedNotchView: View {
    @EnvironmentObject var taskService: TaskService
    @EnvironmentObject var focusTimer: FocusTimerEngine
    @EnvironmentObject var companionStore: CompanionStore
    @EnvironmentObject var meeting: MeetingStateCoordinator
    @EnvironmentObject var preferences: AppPreferences

    var body: some View {
        HStack(spacing: 8) {
            if preferences.showCompanionCollapsed {
                CompanionView(size: 18)
            }
            if let m = meeting.collapsedPriorityMeeting {
                Text(shortTitle(preferences.showEventTitles ? m.title : "Meeting"))
                    .font(BOOTheme.pixelLabel)
                    .foregroundStyle(BOOTheme.primaryText)
                    .lineLimit(1)
                Text(meetingSubtitle)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(BOOTheme.warning)
            } else {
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
        .background(
            Capsule()
                .fill(BOOTheme.panelBackground.opacity(0.94))
                .overlay(Capsule().stroke(BOOTheme.panelBorder, lineWidth: 1))
        )
        .padding(2)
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

    private var meetingSubtitle: String {
        switch meeting.uiState {
        case .onCall: return "CALL"
        case .starting: return "NOW"
        case .upcoming(_, let minutes): return minutes > 0 ? "\(minutes)m" : "NOW"
        case .none: return ""
        }
    }
}
