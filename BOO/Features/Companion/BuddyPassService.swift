import Foundation
import SwiftData
import AppKit
import Combine
import UniformTypeIdentifiers

@MainActor
final class BuddyPassService: ObservableObject {
    private let modelContext: ModelContext
    private let companionStore: CompanionStore

    init(modelContext: ModelContext, companionStore: CompanionStore) {
        self.modelContext = modelContext
        self.companionStore = companionStore
    }

    struct Snapshot {
        let buddyNumber: String
        let name: String
        let status: String
        let adopted: Date
        let daysTogether: Int
        let tasksFed: Int
        let focusedSeconds: Int
        let firstMealTitle: String?
        let snackTitle: String?
        let meetingsSurvived: Int
    }

    func snapshot() -> Snapshot {
        let tasks = (try? modelContext.fetch(FetchDescriptor<TaskItem>())) ?? []
        let completed = tasks.filter(\.isCompleted)
        let sessions = (try? modelContext.fetch(FetchDescriptor<FocusSessionRecord>())) ?? []
        let focused = sessions
            .filter { $0.sessionType == .focus && ($0.status == .completed || $0.status == .interrupted || $0.status == .paused || $0.status == .running) }
            .reduce(0) { $0 + $1.actualFocusSeconds }
        let meetings = ((try? modelContext.fetch(FetchDescriptor<MeetingAttendanceRecord>())) ?? [])
            .filter(\.countedTowardSurvived)
            .count

        let cal = Calendar.current
        let todayCompleted = completed
            .filter { t in
                guard let c = t.completedAt else { return false }
                return cal.isDateInToday(c)
            }
            .sorted { ($0.completedAt ?? .distantPast) < ($1.completedAt ?? .distantPast) }

        let mood = companionStore.profile?.mood ?? .idle
        let status: String
        switch mood {
        case .focusing: status = "FOCUSING"
        case .resting, .timedBreak: status = "RESTING"
        case .meeting: status = "ON A CALL"
        case .hungry: status = "HUNGRY"
        case .fed: status = "FED"
        default:
            status = todayCompleted.isEmpty ? "HUNGRY" : "FED"
        }

        return Snapshot(
            buddyNumber: companionStore.buddyNumberLabel,
            name: companionStore.profile?.name ?? "BOO",
            status: status,
            adopted: companionStore.profile?.adoptedAt ?? Date(),
            daysTogether: companionStore.daysTogether,
            tasksFed: completed.count,
            focusedSeconds: focused,
            firstMealTitle: todayCompleted.first?.title,
            snackTitle: completed.sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }.first?.title,
            meetingsSurvived: meetings
        )
    }

    /// Aggregate-only image — private titles omitted from shared bitmap by default.
    func renderShareImage(includePrivateTitles: Bool = false) -> NSImage {
        let snap = snapshot()
        let size = NSSize(width: 640, height: 400)
        let image = NSImage(size: size)
        image.lockFocus()
        NSColor(calibratedRed: 0.08, green: 0.07, blue: 0.11, alpha: 1).setFill()
        NSBezierPath(roundedRect: NSRect(origin: .zero, size: size), xRadius: 24, yRadius: 24).fill()

        let title = "BOO / BUDDY PASS  \(snap.buddyNumber)" as NSString
        title.draw(at: NSPoint(x: 32, y: 350), withAttributes: [
            .font: NSFont.monospacedSystemFont(ofSize: 14, weight: .semibold),
            .foregroundColor: NSColor.white
        ])
        (snap.name as NSString).draw(at: NSPoint(x: 32, y: 300), withAttributes: [
            .font: NSFont.systemFont(ofSize: 36, weight: .bold),
            .foregroundColor: NSColor.white
        ])
        ("LIVES IN YOUR NOTCH" as NSString).draw(at: NSPoint(x: 32, y: 270), withAttributes: [
            .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .medium),
            .foregroundColor: NSColor.secondaryLabelColor
        ])
        ("STATUS  \(snap.status)" as NSString).draw(at: NSPoint(x: 32, y: 230), withAttributes: [
            .font: NSFont.monospacedSystemFont(ofSize: 16, weight: .bold),
            .foregroundColor: NSColor(calibratedRed: 0.72, green: 0.68, blue: 0.92, alpha: 1)
        ])

        let focused = formatDuration(snap.focusedSeconds)
        let lines = [
            "Together  \(snap.daysTogether) days",
            "Tasks Fed  \(snap.tasksFed)",
            "Focused  \(focused)",
            "Meetings Survived  \(snap.meetingsSurvived)"
        ]
        var y: CGFloat = 170
        for line in lines {
            (line as NSString).draw(at: NSPoint(x: 32, y: y), withAttributes: [
                .font: NSFont.monospacedSystemFont(ofSize: 13, weight: .regular),
                .foregroundColor: NSColor.white
            ])
            y -= 28
        }
        // Draw a simple pixel buddy block
        NSColor(calibratedRed: 0.72, green: 0.68, blue: 0.92, alpha: 1).setFill()
        NSBezierPath(roundedRect: NSRect(x: 480, y: 140, width: 96, height: 96), xRadius: 8, yRadius: 8).fill()
        image.unlockFocus()
        return image
    }

    func copyImage() {
        let image = renderShareImage()
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.writeObjects([image])
    }

    @discardableResult
    func saveImage() -> Bool {
        let image = renderShareImage()
        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            return false
        }
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "BOO-Buddy-Pass.png"
        panel.message = "Save Buddy Pass image"
        // Ensure save UI can appear above the floating notch.
        NSApp.activate(ignoringOtherApps: true)
        let result = panel.runModal()
        guard result == .OK, let url = panel.url else { return false }
        do {
            try png.write(to: url, options: .atomic)
            return true
        } catch {
            NSLog("BOO: failed to save Buddy Pass image: \(error)")
            return false
        }
    }

    private func formatDuration(_ seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }

    func recordMeetingSurvived(eventKey: String) {
        var descriptor = FetchDescriptor<MeetingAttendanceRecord>(
            predicate: #Predicate { $0.eventDedupeKey == eventKey }
        )
        if let existing = try? modelContext.fetch(descriptor).first {
            guard !existing.countedTowardSurvived else { return }
            existing.endedAt = Date()
            existing.countedTowardSurvived = true
        } else {
            let record = MeetingAttendanceRecord(eventDedupeKey: eventKey)
            record.endedAt = Date()
            record.countedTowardSurvived = true
            modelContext.insert(record)
        }
        try? modelContext.save()
        objectWillChange.send()
    }
}
