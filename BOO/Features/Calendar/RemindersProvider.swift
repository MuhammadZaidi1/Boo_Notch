import Foundation
import EventKit

@MainActor
final class RemindersProvider: ObservableObject {
    private let store = EKEventStore()
    @Published var status: String = "notDetermined"
    @Published var lists: [EKCalendar] = []

    func refreshStatus() {
        let s = EKEventStore.authorizationStatus(for: .reminder)
        switch s {
        case .fullAccess, .authorized: status = "connected"
        case .denied, .restricted: status = "denied"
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
            store.fetchReminders(matching: predicate) { reminders in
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
            store.fetchReminders(matching: predicate) { [store] items in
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
