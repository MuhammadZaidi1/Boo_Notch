import SwiftUI
import AppKit
import EventKit

struct FocusCardView: View {
    @EnvironmentObject var focusTimer: FocusTimerEngine
    @EnvironmentObject var companionStore: CompanionStore

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Timer")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.9))
                Spacer()
                Text(statusLabel)
                    .font(BOOTheme.pixelLabel)
                    .foregroundStyle(Color.white.opacity(0.75))
            }

            Spacer(minLength: 0)
            Text(focusTimer.formattedRemaining())
                .font(.system(size: 30, weight: .medium, design: .monospaced))
                .foregroundStyle(Color.white)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Spacer(minLength: 0)

            HStack(spacing: 14) {
                Button(action: primaryAction) {
                    Label(primaryTitle, systemImage: primaryIcon)
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 14)
                        .frame(height: 28)
                        .background(Capsule().fill(Color.white.opacity(0.92)))
                        .foregroundStyle(Color.black.opacity(0.8))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .help(primaryTitle)

                Button { focusTimer.skip() } label: {
                    Image(systemName: "forward.end.fill")
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.white.opacity(0.16)))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.white.opacity(0.9))
                .help("Skip")

                Button {
                    focusTimer.startBreak(long: false)
                    companionStore.setMood(.timedBreak)
                } label: {
                    Text("Break").font(BOOTheme.pixelLabel)
                        .padding(.horizontal, 12)
                        .frame(height: 28)
                        .background(Capsule().fill(Color.white.opacity(0.16)))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.white.opacity(0.9))
                .help("Start a break")
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: BOOTheme.cardCorner).fill(BOOTheme.focusCard))
        .layoutPriority(0)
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

/// Compact, Apple-Reminders-style card backed by EventKit; independent of the focus timer.
struct RemindersCardView: View {
    @ObservedObject var reminders: RemindersProvider
    @EnvironmentObject var preferences: AppPreferences
    @State private var draft = ""

    private var ids: [String] { preferences.enabledReminderListIDs }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Reminders").font(.system(size: 12, weight: .bold))
                Spacer()
                if reminders.status == "connected" {
                    Text("\(reminders.items.filter { !$0.isCompleted }.count)")
                        .font(BOOTheme.pixelLabel).foregroundStyle(BOOTheme.inkSecondary)
                }
            }
            if reminders.status == "connected" {
                if reminders.items.isEmpty {
                    Text("All clear").font(.system(size: 11, weight: .medium))
                        .foregroundStyle(BOOTheme.inkSecondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            ForEach(reminders.items) { item in row(item) }
                        }
                    }
                }
                if let err = reminders.errorMessage {
                    Text(err).font(.system(size: 9)).foregroundStyle(Color(red: 0.7, green: 0.1, blue: 0.1)).lineLimit(2)
                }
                HStack(spacing: 6) {
                    Image(systemName: "plus").font(.system(size: 10, weight: .bold)).foregroundStyle(BOOTheme.inkSecondary)
                    FocusableTextField(text: $draft, placeholder: "New Reminder", fontSize: 12, onSubmit: add)
                        .frame(height: 22)
                }
                .padding(.horizontal, 8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.6)))
            } else {
                VStack(spacing: 6) {
                    Text(reminders.status == "denied" || reminders.status == "restricted" ? "Reminders access is off. Enable BOO in System Settings → Privacy & Security → Reminders." : "Show your Apple Reminders here.")
                        .font(.system(size: 11)).foregroundStyle(BOOTheme.inkSecondary).multilineTextAlignment(.center)
                    if reminders.status != "denied" && reminders.status != "restricted" {
                        Button("Allow access") { Task { _ = await reminders.requestAccess(); await reminders.reload(listIDs: ids) } }
                            .buttonStyle(.plain).font(.system(size: 11, weight: .bold)).underline()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .foregroundStyle(BOOTheme.ink)
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: BOOTheme.cardCorner).fill(BOOTheme.reminderCard))
        .task { await reminders.reload(listIDs: ids) }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in
            Task { await reminders.reload(listIDs: ids) }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await reminders.reload(listIDs: ids) }
        }
        .onChange(of: ids) { _, _ in Task { await reminders.reload(listIDs: ids) } }
    }

    private func row(_ item: ReminderRow) -> some View {
        HStack(alignment: .top, spacing: 4) {
            TaskCheckbox(isChecked: item.isCompleted, diameter: 15, hit: 24) {
                Task { await reminders.setCompleted(id: item.id, !item.isCompleted, listIDs: ids) }
            }
            Text(item.title)
                .font(.system(size: 12, weight: .medium))
                .strikethrough(item.isCompleted)
                .foregroundStyle(item.isCompleted ? BOOTheme.inkTertiary : BOOTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)
        }
    }

    private func add() {
        let t = draft
        draft = ""
        Task { await reminders.add(title: t, listIDs: ids) }
    }
}
