import Foundation
import SwiftData
import Combine

@MainActor
final class NotepadService: ObservableObject {
    private let modelContext: ModelContext
    /// In-memory mirror — not @Published so keystrokes don't rebuild the editor.
    private(set) var todayContent: String = ""
    @Published private(set) var dayKey: String = ""
    @Published private(set) var wordCount: Int = 0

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
        wordCount = Self.countWords(todayContent)
    }

    /// Persist without forcing SwiftUI to recreate the text view on every character.
    func save(_ content: String) {
        todayContent = content
        wordCount = Self.countWords(content)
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

    static func key(for date: Date) -> String {
        let f = DateFormatter()
        f.calendar = .current
        f.locale = .current
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    private static func countWords(_ text: String) -> Int {
        text.split { $0.isWhitespace || $0.isNewline }.filter { !$0.isEmpty }.count
    }
}
