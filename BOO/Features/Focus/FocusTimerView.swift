import SwiftUI

struct FocusCardView: View {
    @EnvironmentObject var focusTimer: FocusTimerEngine
    @EnvironmentObject var companionStore: CompanionStore

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Timer")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.white.opacity(0.9))

            Text("Independent of tasks")
                .font(.system(size: 9))
                .foregroundStyle(Color.white.opacity(0.55))

            Spacer(minLength: 0)

            Text(focusTimer.formattedRemaining())
                .font(BOOTheme.monoLarge)
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .minimumScaleFactor(0.5)
                .lineLimit(1)

            Text(statusLabel)
                .font(BOOTheme.pixelLabel)
                .foregroundStyle(Color.white.opacity(0.75))
                .frame(maxWidth: .infinity)

            HStack(spacing: 8) {
                Button(action: primaryAction) {
                    Label(primaryTitle, systemImage: primaryIcon)
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(Color.white.opacity(0.92)))
                        .foregroundStyle(Color.black.opacity(0.8))
                }
                .buttonStyle(.plain)
                .help(primaryTitle)

                Button { focusTimer.skip() } label: {
                    Image(systemName: "forward.end.fill")
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.white.opacity(0.85))
                .help("Skip")

                Button {
                    focusTimer.startBreak(long: false)
                    companionStore.setMood(.timedBreak)
                } label: {
                    Text("Break").font(BOOTheme.pixelLabel)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.white.opacity(0.85))
            }
            .frame(maxWidth: .infinity)
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: BOOTheme.cardCorner).fill(BOOTheme.focusCard))
    }

    private var statusLabel: String {
        switch focusTimer.state {
        case .runningFocus: return "Focusing"
        case .pausedManual: return "ON BREAK"
        case .timedBreak(let long): return long ? "Long break" : "Short break"
        case .completed: return "Session done"
        case .idle: return "Ready"
        }
    }

    private var primaryTitle: String {
        switch focusTimer.state {
        case .runningFocus: return "Pause"
        case .pausedManual, .completed, .idle: return "Start"
        case .timedBreak: return "Pause"
        }
    }

    private var primaryIcon: String {
        switch focusTimer.state {
        case .runningFocus, .timedBreak: return "pause.fill"
        default: return "play.fill"
        }
    }

    private func primaryAction() {
        switch focusTimer.state {
        case .runningFocus, .timedBreak:
            focusTimer.pause(reason: .manual)
            companionStore.setMood(.resting)
        case .pausedManual:
            focusTimer.resume()
            companionStore.setMood(.focusing)
        case .idle, .completed:
            focusTimer.startFocus(for: nil)
            companionStore.setMood(.focusing)
        }
    }
}
