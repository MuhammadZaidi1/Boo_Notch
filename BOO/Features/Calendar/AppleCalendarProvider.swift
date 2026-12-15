import Foundation
import EventKit

@MainActor
final class AppleCalendarProvider: CalendarProvider {
    let providerID = "eventkit"
    private let store = EKEventStore()

    func connectionStatus() async -> String {
        let status = EKEventStore.authorizationStatus(for: .event)
        switch status {
        case .fullAccess, .authorized: return "connected"
        case .denied, .restricted: return "denied"
        case .writeOnly: return "writeOnly"
        case .notDetermined: return "notDetermined"
        @unknown default: return "unknown"
        }
    }

    func requestAccess() async -> Bool {
        do {
            return try await store.requestFullAccessToEvents()
        } catch {
            return false
        }
    }

    func listCalendars() async throws -> [CalendarSourceInfo] {
        store.calendars(for: .event).map {
            CalendarSourceInfo(
                id: $0.calendarIdentifier,
                title: $0.title,
                sourceLabel: $0.source.title,
                isEnabled: true
            )
        }
    }

    func fetchEvents(from: Date, to: Date) async throws -> [CalendarEventDTO] {
        let status = await connectionStatus()
        guard status == "connected" else { return [] }
        let predicate = store.predicateForEvents(withStart: from, end: to, calendars: nil)
        let events = store.events(matching: predicate)
        return events.map { event in
            let url = Self.extractMeetingURL(from: event)
            let key = "ek:\(event.eventIdentifier ?? UUID().uuidString):\(event.startDate.timeIntervalSince1970)"
            return CalendarEventDTO(
                dedupeKey: key,
                eventID: event.eventIdentifier ?? key,
                calendarID: event.calendar.calendarIdentifier,
                source: "eventkit",
                title: event.title ?? "Untitled",
                startAt: event.startDate,
                endAt: event.endDate,
                isAllDay: event.isAllDay,
                meetingURL: url,
                location: event.location
            )
        }
    }

    static func extractMeetingURL(from event: EKEvent) -> URL? {
        if let url = event.url { return url }
        let text = [event.notes, event.location].compactMap { $0 }.joined(separator: "\n")
        let pattern = #"https?://[^\s<>\"]+"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, range: range),
              let swiftRange = Range(match.range, in: text) else { return nil }
        return URL(string: String(text[swiftRange]))
    }
}
