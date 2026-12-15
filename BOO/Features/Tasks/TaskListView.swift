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
            .foregroundStyle(Color.black.opacity(0.75))

            let visible = taskService.visiblePage(limit: max(preferences.tasksBeforeMore, 6))
            if visible.isEmpty {
                Text("Add as many tasks as you like")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.black.opacity(0.5))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(visible, id: \.id) { task in
                            taskRow(task)
                        }
                    }
                }
                if taskService.hasMore(limit: max(preferences.tasksBeforeMore, 6)) || taskService.pageOffset > 0 {
                    Button("+MORE") {
                        taskService.pageMore(limit: max(preferences.tasksBeforeMore, 6))
                    }
                    .font(BOOTheme.pixelLabel)
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.black.opacity(0.65))
                }
            }

            HStack(spacing: 6) {
                FocusableTextField(text: $draft, placeholder: "Add another task…", onSubmit: add)
                    .frame(minHeight: 28)
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(Color.black.opacity(0.7))
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: add)
                    .help("Add task")
            }
            .padding(6)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.35)))
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: BOOTheme.cardCorner).fill(BOOTheme.tasksCard))
    }

    @ViewBuilder
    private func taskRow(_ task: TaskItem) -> some View {
        HStack(spacing: 8) {
            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.black.opacity(task.isCompleted ? 0.45 : 0.7))
                .frame(width: 36, height: 36)
                .contentShape(Rectangle())
                .onTapGesture { toggleComplete(task) }
                .help(task.isCompleted ? "Mark incomplete" : "Mark complete")
                .accessibilityLabel(task.isCompleted ? "Mark incomplete" : "Mark complete")
                .accessibilityAddTraits(.isButton)

            Group {
                if editingID == task.id, !task.isCompleted {
                    FocusableTextField(text: $editText, placeholder: "Title", onSubmit: {
                        taskService.updateTitle(task, title: editText)
                        editingID = nil
                    })
                    .frame(minHeight: 22)
                } else {
                    Text(task.title)
                        .font(.system(size: 12, weight: .semibold))
                        .strikethrough(task.isCompleted, color: Color.black.opacity(0.55))
                        .foregroundStyle(Color.black.opacity(task.isCompleted ? 0.45 : 0.85))
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            guard !task.isCompleted else { return }
                            editingID = task.id
                            editText = task.title
                        }
                }
            }

            if let url = task.url {
                Text("OPEN")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.65))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                    .onTapGesture { NSWorkspace.shared.open(url) }
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.28)))
        .opacity(task.isCompleted ? 0.85 : 1)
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
            if live.source == .reminder, let rid = live.sourceRecordID {
                Task {
                    _ = await DependencyContainer.shared.calendarSyncService.reminders.completeReminder(id: rid)
                }
            }
        }
    }
}
