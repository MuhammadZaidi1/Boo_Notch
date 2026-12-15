import Foundation
import SwiftData
import Combine

@MainActor
final class TaskService: ObservableObject {
    private let modelContext: ModelContext
    @Published private(set) var tasks: [TaskItem] = []
    @Published var pageOffset: Int = 0

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        refresh()
    }

    func refresh() {
        var descriptor = FetchDescriptor<TaskItem>(
            sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.createdAt, order: .reverse)]
        )
        tasks = (try? modelContext.fetch(descriptor)) ?? []
    }

    var openTasks: [TaskItem] { tasks.filter { !$0.isCompleted } }
    var activeTask: TaskItem? { tasks.first(where: { $0.isActiveFocus && !$0.isCompleted }) }

    func addTask(title: String, urlString: String? = nil) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let urlString, !Self.isValidHTTPURL(urlString) { return }
        let order = (openTasks.map(\.sortOrder).min() ?? 1) - 1
        let item = TaskItem(title: trimmed, urlString: urlString, sortOrder: order)
        modelContext.insert(item)
        save()
        refresh()
    }

    func updateTitle(_ task: TaskItem, title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        task.title = trimmed
        task.updatedAt = Date()
        save()
        refresh()
    }

    func setURL(_ task: TaskItem, urlString: String?) {
        if let urlString, !Self.isValidHTTPURL(urlString) { return }
        task.urlString = urlString
        task.updatedAt = Date()
        save()
        refresh()
    }

    func complete(_ task: TaskItem) {
        task.isCompleted = true
        task.completedAt = Date()
        task.isActiveFocus = false
        task.updatedAt = Date()
        save()
        refresh()
    }

    func reopen(_ task: TaskItem) {
        task.isCompleted = false
        task.completedAt = nil
        task.updatedAt = Date()
        save()
        refresh()
    }

    func delete(_ task: TaskItem) {
        modelContext.delete(task)
        save()
        refresh()
    }

    func setActiveFocus(_ task: TaskItem) {
        for t in tasks where t.isActiveFocus {
            t.isActiveFocus = false
        }
        task.isActiveFocus = true
        task.updatedAt = Date()
        save()
        refresh()
    }

    func clearActiveFocus() {
        for t in tasks where t.isActiveFocus {
            t.isActiveFocus = false
        }
        save()
        refresh()
    }

    func reorder(from source: IndexSet, to destination: Int, visible: [TaskItem]) {
        var items = visible
        items.move(fromOffsets: source, toOffset: destination)
        for (idx, item) in items.enumerated() {
            item.sortOrder = idx
        }
        save()
        refresh()
    }

    func addFocusSeconds(_ seconds: Int, to taskID: UUID) {
        guard let task = tasks.first(where: { $0.id == taskID }) else { return }
        task.totalFocusSeconds += max(0, seconds)
        task.updatedAt = Date()
        save()
        refresh()
    }

    func upsertReminderTask(
        sourceRecordID: String,
        sourceListID: String,
        title: String,
        isCompleted: Bool
    ) {
        if let existing = tasks.first(where: { $0.sourceRecordID == sourceRecordID }) {
            existing.title = title
            existing.isCompleted = isCompleted
            existing.completedAt = isCompleted ? (existing.completedAt ?? Date()) : nil
            existing.updatedAt = Date()
        } else if !isCompleted {
            let item = TaskItem(
                title: title,
                sortOrder: openTasks.count,
                source: .reminder,
                sourceRecordID: sourceRecordID,
                sourceListID: sourceListID
            )
            modelContext.insert(item)
        }
        save()
        refresh()
    }

    /// Open tasks first, then completed (kept visible with strikethrough — not removed).
    var listedTasks: [TaskItem] {
        let open = tasks.filter { !$0.isCompleted }
            .sorted { ($0.sortOrder, $0.createdAt) < ($1.sortOrder, $1.createdAt) }
        let done = tasks.filter(\.isCompleted)
            .sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
        return open + done
    }

    func visiblePage(limit: Int) -> [TaskItem] {
        let all = listedTasks
        guard !all.isEmpty else { return [] }
        let start = min(pageOffset, max(0, all.count - 1))
        let end = min(start + limit, all.count)
        return Array(all[start..<end])
    }

    func hasMore(limit: Int) -> Bool {
        listedTasks.count > pageOffset + limit
    }

    func pageMore(limit: Int) {
        if hasMore(limit: limit) {
            pageOffset += limit
        } else {
            pageOffset = 0
        }
    }

    static func isValidHTTPURL(_ string: String) -> Bool {
        guard let url = URL(string: string),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host != nil else { return false }
        return true
    }

    private func save() {
        try? modelContext.save()
    }
}
