import Foundation
import SwiftData

@Model
final class DailyNote {
    @Attribute(.unique) var dayKey: String
    var content: String
    var updatedAt: Date

    init(dayKey: String, content: String = "") {
        self.dayKey = dayKey
        self.content = content
        self.updatedAt = Date()
    }
}
