import Foundation

struct CalendarEventDTO: Identifiable, Equatable {
    var id: String { dedupeKey }
    let dedupeKey: String
    let eventID: String
    let calendarID: String
    let source: String
    let title: String
    let startAt: Date
    let endAt: Date
    let isAllDay: Bool
    let meetingURL: URL?
    let location: String?
}

struct CalendarSourceInfo: Identifiable {
    let id: String
    let title: String
    let sourceLabel: String
    let isEnabled: Bool
}

protocol CalendarProvider: AnyObject {
    var providerID: String { get }
    func connectionStatus() async -> String
    func fetchEvents(from: Date, to: Date) async throws -> [CalendarEventDTO]
    func listCalendars() async throws -> [CalendarSourceInfo]
}
