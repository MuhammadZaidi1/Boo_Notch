import Foundation
import SwiftData

@Model
final class CachedCalendarEvent {
    @Attribute(.unique) var dedupeKey: String
    var eventID: String
    var calendarID: String
    var source: String
    var title: String
    var startAt: Date
    var endAt: Date
    var isAllDay: Bool
    var meetingURLString: String?
    var location: String?
    var updatedAt: Date

    var meetingURL: URL? {
        guard let meetingURLString, let u = URL(string: meetingURLString) else { return nil }
        return u
    }

    init(
        dedupeKey: String,
        eventID: String,
        calendarID: String,
        source: String,
        title: String,
        startAt: Date,
        endAt: Date,
        isAllDay: Bool,
        meetingURLString: String?,
        location: String?
    ) {
        self.dedupeKey = dedupeKey
        self.eventID = eventID
        self.calendarID = calendarID
        self.source = source
        self.title = title
        self.startAt = startAt
        self.endAt = endAt
        self.isAllDay = isAllDay
        self.meetingURLString = meetingURLString
        self.location = location
        self.updatedAt = Date()
    }
}
