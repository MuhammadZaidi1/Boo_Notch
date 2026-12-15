import Foundation
import SwiftData

@Model
final class MeetingAttendanceRecord {
    @Attribute(.unique) var id: UUID
    var eventDedupeKey: String
    var joinedAt: Date
    var endedAt: Date?
    var countedTowardSurvived: Bool

    init(eventDedupeKey: String) {
        self.id = UUID()
        self.eventDedupeKey = eventDedupeKey
        self.joinedAt = Date()
        self.endedAt = nil
        self.countedTowardSurvived = false
    }
}
