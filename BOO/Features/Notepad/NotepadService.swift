import Foundation
import SwiftData
import Combine

@MainActor
final class NotepadService: ObservableObject {
    private let modelContext: ModelContext
    @Published var todayContent: String = ""
    @Published private(set) var dayKey: String = ""

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func ensureToday() {
        dayKey = Self.key(for: Date())
        let key = dayKey
        var descriptor = FetchDescriptor<DailyNote>(predicate: #Predicate { $0.dayKey == key })
        if let note = try? modelContext.fetch(descriptor).first {
            todayContent = note.content
        } else {
            let note = DailyNote(dayKey: key)
            modelContext.insert(note)
            try? modelContext.save()
            todayContent = ""
        }
    }

    func save(_ content: String) {
        todayContent = content
        let key = dayKey.isEmpty ? Self.key(for: Date()) : dayKey
        var descriptor = FetchDescriptor<DailyNote>(predicate: #Predicate { $0.dayKey == key })
        if let note = try? modelContext.fetch(descriptor).first {
            note.content = content
            note.updatedAt = Date()
        } else {
            modelContext.insert(DailyNote(dayKey: key, content: content))
        }
        try? modelContext.save()
    }

    var wordCount: Int {
        todayContent.split { $0.isWhitespace || $0.isNewline }.filter { !$0.isEmpty }.count
    }

    static func key(for date: Date) -> String {
        let f = DateFormatter()
        f.calendar = .current
        f.locale = .current
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}
