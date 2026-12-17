import SwiftUI
import AppKit

struct TasksCardView: View {
    @EnvironmentObject var taskService: TaskService
    @EnvironmentObject var companionStore: CompanionStore
    @EnvironmentObject var preferences: AppPreferences
    @State private var draft = ""
    @State private var editingID: UUID?
    @State private var editText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tasks")
                    .font(.system(size: 12, weight: .bold))
                Spacer()
                Text("\(taskService.openTasks.count) open")
                    .font(BOOTheme.pixelLabel)
            }
            .foregroundStyle(BOOTheme.ink)

            let all = taskService.listedTasks
            if all.isEmpty {
                Text("Add as many tasks as you like")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(BOOTheme.inkSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else {
                // ~4 rows fit; the rest scrolls, so the card never grows.
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 6) {
                        ForEach(all, id: \.id) { task in
                            taskRow(task)
                        }
                    }
                    .padding(.bottom, 8)
                }
                .frame(maxHeight: .infinity)
                .mask(
                    VStack(spacing: 0) {
                        Color.black
                        LinearGradient(colors: [.black, .black.opacity(0.35)], startPoint: .top, endPoint: .bottom).frame(height: 10)
                    }
                )
            }

            HStack(spacing: 6) {
                FocusableTextField(text: $draft, placeholder: "Add another task…", fontSize: 12, onSubmit: add)
                    .frame(minHeight: 28)
                    .padding(.leading, 4)
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(BOOTheme.ink)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: add)
                    .help("Add task")
            }
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.55)))
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: BOOTheme.cardCorner).fill(BOOTheme.tasksCard))
    }

    @ViewBuilder
    private func taskRow(_ task: TaskItem) -> some View {
        HStack(alignment: .top, spacing: 8) {
            TaskCheckbox(isChecked: task.isCompleted, hit: 30) { toggleComplete(task) }

            Group {
                if editingID == task.id, !task.isCompleted {
                    FocusableTextField(text: $editText, placeholder: "Title", onSubmit: {
                        taskService.updateTitle(task, title: editText)
                        editingID = nil
                    })
                    .frame(minHeight: 22)
                    .padding(.vertical, 4)
                } else {
                    Text(task.title)
                        .font(.system(size: 12, weight: .semibold))
                        .strikethrough(task.isCompleted, color: BOOTheme.inkSecondary)
                        .foregroundStyle(task.isCompleted ? BOOTheme.inkTertiary : BOOTheme.ink)
                        .animation(.easeOut(duration: 0.2), value: task.isCompleted)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 7) // first line centres on the 30pt checkbox; same padding below
                        .contentShape(Rectangle())
                        .onTapGesture {
                            guard !task.isCompleted else { return }
                            editingID = task.id
                            editText = task.title
                        }
                }
            }

            if task.isCompleted {
                TaskDeleteButton { taskService.delete(task) }
            }

            if let url = task.url {
                Text("OPEN")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(BOOTheme.ink)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                    .onTapGesture { NSWorkspace.shared.open(url) }
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(task.isCompleted ? 0.22 : 0.42)))
        .animation(.easeOut(duration: 0.2), value: task.isCompleted)
    }

    /// Soft, short "pop" at low volume.
    /// NSSound(named:) hands back one shared instance, and play() on an instance that is already playing does
    /// nothing, so quick successive completions were silent. Each completion plays its own copy.
    @MainActor private static var playing: [NSSound] = []
    @MainActor private static func playDoneSound() {
        guard let sound = NSSound(named: "Pop")?.copy() as? NSSound else { return }
        playing.removeAll { !$0.isPlaying }
        sound.volume = 0.18
        sound.play()
        playing.append(sound) // keep it alive until it finishes
    }

    private func add() {
        let title = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        taskService.addTask(title: title)
        draft = ""
    }

    private func toggleComplete(_ task: TaskItem) {
        let id = task.id
        guard let live = taskService.tasks.first(where: { $0.id == id }) else { return }
        if live.isCompleted {
            taskService.reopen(live)
        } else {
            taskService.complete(live)
            companionStore.markFed()
            if preferences.soundEffects { Self.playDoneSound() }
            if live.source == .reminder, let rid = live.sourceRecordID {
                Task {
                    _ = await DependencyContainer.shared.calendarSyncService.reminders.completeReminder(id: rid)
                }
            }
        }
    }
}

/// Round checkbox: ring → filled ink disc with a stroke-drawn checkmark. 36pt hit target, 20pt visual.
struct TaskCheckbox: View {
    let isChecked: Bool
    var diameter: CGFloat = 20
    var hit: CGFloat = 36
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(BOOTheme.ink.opacity(isChecked ? 0 : 0.6), lineWidth: 1.75)
            Circle()
                .fill(BOOTheme.ink)
                .scaleEffect(isChecked ? 1 : 0.2)
                .opacity(isChecked ? 1 : 0)
            CheckShape()
                .trim(from: 0, to: isChecked ? 1 : 0)
                .stroke(Color.white, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                .padding(5.5)
        }
        .frame(width: diameter, height: diameter)
        .scaleEffect(pressed ? 0.88 : 1)
        .frame(width: hit, height: hit)
        .contentShape(Rectangle())
        .animation(.spring(response: 0.32, dampingFraction: 0.68), value: isChecked)
        .animation(.easeOut(duration: 0.12), value: pressed)
        .onTapGesture(perform: action)
        .onLongPressGesture(minimumDuration: 60, pressing: { pressed = $0 }, perform: {})
        .help(isChecked ? "Mark incomplete" : "Mark complete")
        .accessibilityLabel(isChecked ? "Mark incomplete" : "Mark complete")
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(isChecked ? "Completed" : "Open")
    }
}

private struct CheckShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + r.width * 0.05, y: r.midY + r.height * 0.05))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.38, y: r.maxY - r.height * 0.1))
        p.addLine(to: CGPoint(x: r.maxX - r.width * 0.02, y: r.minY + r.height * 0.1))
        return p
    }
}

/// Tiny trash button for completed tasks; turns red on hover.
private struct TaskDeleteButton: View {
    let action: () -> Void
    @State private var hovering = false
    var body: some View {
        Button(action: action) {
            Image(systemName: "trash")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(hovering ? Color(red: 0.82, green: 0.15, blue: 0.15) : BOOTheme.inkTertiary)
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
        .help("Delete task")
        .accessibilityLabel("Delete task")
    }
}
