import Foundation
import EventKit

struct ReminderRow: Identifiable, Equatable {
    let id: String
    let listID: String
    let title: String
    let isCompleted: Bool
    let created: Date
}

@MainActor
final class RemindersProvider: ObservableObject {
    private let store = EKEventStore()
    @Published var status: String = "notDetermined"
    @Published var lists: [EKCalendar] = []
    @Published private(set) var items: [ReminderRow] = []
    @Published private(set) var errorMessage: String?

    /// Incomplete reminders plus ones completed today, so a check can be undone.
    func reload(listIDs: [String]) async {
        refreshStatus()
        guard status == "connected" else { items = []; return }
        store.refreshSourcesIfNecessary() // pull the latest iCloud changes (e.g. made on iPhone)
        lists = store.calendars(for: .reminder)
        let cals = lists.filter { listIDs.isEmpty || listIDs.contains($0.calendarIdentifier) }
        let startOfDay = Calendar.current.startOfDay(for: Date())
        let predicate = store.predicateForReminders(in: cals.isEmpty ? nil : cals)
        let rows: [ReminderRow] = await withCheckedContinuation { cont in
            store.fetchReminders(matching: predicate) { @Sendable reminders in
                let mapped = (reminders ?? []).compactMap { r -> ReminderRow? in
                    if r.isCompleted, (r.completionDate ?? .distantPast) < startOfDay { return nil }
                    return ReminderRow(id: r.calendarItemIdentifier, listID: r.calendar.calendarIdentifier,
                                       title: r.title ?? "Reminder", isCompleted: r.isCompleted,
                                       created: r.creationDate ?? .distantPast)
                }
                cont.resume(returning: mapped)
            }
        }
        items = rows.sorted { $0.created < $1.created }
        errorMessage = nil
    }

    func setCompleted(id: String, _ done: Bool, listIDs: [String]) async {
        guard let r = store.calendarItem(withIdentifier: id) as? EKReminder else { return }
        r.isCompleted = done
        r.completionDate = done ? Date() : nil
        do { try store.save(r, commit: true) } catch { errorMessage = "Couldn’t update the reminder: \(error.localizedDescription)" }
        await reload(listIDs: listIDs)
    }

    func add(title: String, listIDs: [String]) async {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, status == "connected" else { return }
        let r = EKReminder(eventStore: store)
        r.title = t
        let target = lists.first { listIDs.contains($0.calendarIdentifier) && $0.allowsContentModifications }
        guard let cal = target ?? store.defaultCalendarForNewReminders() ?? lists.first(where: { $0.allowsContentModifications }) else {
            errorMessage = "No Reminders list can be written to. Open the Reminders app and create one."
            return
        }
        r.calendar = cal
        do { try store.save(r, commit: true) } catch { errorMessage = "Couldn’t add the reminder: \(error.localizedDescription)" }
        await reload(listIDs: listIDs)
    }

    func refreshStatus() {
        let s = EKEventStore.authorizationStatus(for: .reminder)
        switch s {
        case .fullAccess, .authorized: status = "connected"
        case .denied: status = "denied"
        case .restricted: status = "restricted"
        case .writeOnly: status = "writeOnly"
        case .notDetermined: status = "notDetermined"
        default: status = "unknown"
        }
    }

    func requestAccess() async -> Bool {
        do {
            let ok = try await store.requestFullAccessToReminders()
            refreshStatus()
            if ok { lists = store.calendars(for: .reminder) }
            return ok
        } catch {
            refreshStatus()
            return false
        }
    }

    func loadLists() {
        refreshStatus()
        guard status == "connected" else { return }
        lists = store.calendars(for: .reminder)
    }

    func fetchOpenReminders(listIDs: [String]) async -> [(id: String, listID: String, title: String)] {
        guard status == "connected" else { return [] }
        let calendars = lists.filter { listIDs.isEmpty || listIDs.contains($0.calendarIdentifier) }
        let predicate = store.predicateForIncompleteReminders(
            withDueDateStarting: nil,
            ending: nil,
            calendars: calendars.isEmpty ? nil : calendars
        )
        return await withCheckedContinuation { cont in
            store.fetchReminders(matching: predicate) { @Sendable reminders in
                let mapped = (reminders ?? []).compactMap { r -> (String, String, String)? in
                    guard let id = r.calendarItemIdentifier as String? else { return nil }
                    return (id, r.calendar.calendarIdentifier, r.title ?? "Reminder")
                }
                cont.resume(returning: mapped.map { (id: $0.0, listID: $0.1, title: $0.2) })
            }
        }
    }

    func completeReminder(id: String) async -> Bool {
        guard status == "connected" else { return false }
        let predicate = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
        return await withCheckedContinuation { cont in
            store.fetchReminders(matching: predicate) { @Sendable [store] items in
                guard let reminder = (items ?? []).first(where: { $0.calendarItemIdentifier == id }) else {
                    cont.resume(returning: false)
                    return
                }
                reminder.isCompleted = true
                reminder.completionDate = Date()
                do {
                    try store.save(reminder, commit: true)
                    cont.resume(returning: true)
                } catch {
                    cont.resume(returning: false)
                }
            }
        }
    }
}
