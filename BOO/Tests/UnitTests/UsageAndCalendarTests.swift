import XCTest
import SwiftUI
@testable import BOO

@MainActor
final class UsageAndCalendarTests: XCTestCase {
    func testUsageUnknownNotZero() async throws {
        let keychain = KeychainStore(service: "app.boo.companion.tests.\(UUID().uuidString)")
        let provider = CodexUsageProvider(keychain: keychain)
        let snap = try await provider.refreshUsage()
        XCTAssertEqual(snap.freshness, .unavailable)
        XCTAssertTrue(snap.windows.isEmpty || snap.windows.allSatisfy { $0.usedPercent == nil })
    }

    func testCalendarDedup() {
        let a = CalendarEventDTO(
            dedupeKey: "a", eventID: "1", calendarID: "c", source: "eventkit",
            title: "Sync", startAt: Date(timeIntervalSince1970: 1000),
            endAt: Date(timeIntervalSince1970: 1900), isAllDay: false, meetingURL: nil, location: nil
        )
        let b = CalendarEventDTO(
            dedupeKey: "b", eventID: "2", calendarID: "g", source: "google-oauth",
            title: "Sync", startAt: Date(timeIntervalSince1970: 1000),
            endAt: Date(timeIntervalSince1970: 1900), isAllDay: false, meetingURL: nil, location: nil
        )
        let result = CalendarSyncService.deduplicate([a, b])
        XCTAssertEqual(result.count, 1)
    }

    func testBuddyPassMeetingsIncrementOnce() throws {
        let persistence = PersistenceController(inMemory: true)
        let companion = CompanionStore(modelContext: persistence.mainContext)
        companion.ensureProfile()
        let buddy = BuddyPassService(modelContext: persistence.mainContext, companionStore: companion)
        buddy.recordMeetingSurvived(eventKey: "meet-1")
        buddy.recordMeetingSurvived(eventKey: "meet-1")
        XCTAssertEqual(buddy.snapshot().meetingsSurvived, 1)
    }

    func testTaskURLValidation() {
        XCTAssertTrue(TaskService.isValidHTTPURL("https://ok.com"))
        XCTAssertFalse(TaskService.isValidHTTPURL("file:///tmp/x"))
        XCTAssertFalse(TaskService.isValidHTTPURL("not a url"))
    }

    func testICSParsesFoldedTZAndWeeklyRecurrence() {
        let ics = """
        BEGIN:VCALENDAR
        BEGIN:VEVENT
        UID:a1
        SUMMARY:Standup\\, daily
        DTSTART;TZID=America/New_York:20260105T090000
        DTEND;TZID=America/New_York:20260105T093000
        RRULE:FREQ=WEEKLY;BYDAY=MO,WE;COUNT=4
        END:VEVENT
        BEGIN:VEVENT
        UID:b1
        SUMMARY:Holiday
        DTSTART;VALUE=DATE:20260110
        END:VEVENT
        END:VCALENDAR
        """.replacingOccurrences(of: "\n        ", with: "\n")
        let from = Date(timeIntervalSince1970: 1_767_000_000) // 2025-12-29
        let evs = ICalParser.parse(text: ics, rangeStart: from, rangeEnd: from.addingTimeInterval(60 * 86400))
        XCTAssertEqual(evs.filter { $0.eventID == "a1" }.count, 4)
        XCTAssertEqual(evs.first { $0.eventID == "a1" }?.title, "Standup, daily")
        XCTAssertTrue(evs.first { $0.eventID == "b1" }?.isAllDay ?? false)
    }

    func testWebcalNormalizes() {
        XCTAssertEqual(ICalendarFeedProvider.normalize("webcal://x.com/a.ics")?.absoluteString, "https://x.com/a.ics")
        XCTAssertNil(ICalendarFeedProvider.normalize("file:///etc/passwd"))
    }

    func testAchievementCardRendersAtFullResolution() throws {
        let snap = BuddyPassService.Snapshot(buddyNumber: "N° 0042", name: "BOO", status: "FED", adopted: Date(), daysTogether: 3,
                                             tasksFed: 12, focusedSeconds: 5400, firstMealTitle: nil, snackTitle: nil, meetingsSurvived: 2)
        let r = ImageRenderer(content: AchievementCardView(snap: snap, look: .mint, outfit: .crown))
        r.scale = 3
        let cg = try XCTUnwrap(r.cgImage)
        XCTAssertEqual(cg.width, 1920)
        XCTAssertEqual(cg.height, 1200)
        if let dir = ProcessInfo.processInfo.environment["BOO_TEST_PNG_DIR"] {
            try NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: dir + "/card.png"))
            let g = ImageRenderer(content: HStack(spacing: 12) { ForEach(CompanionLook.allCases) { l in CompanionFace(look: l, size: 60, outfit: .none, blinks: false) } }
                .padding(20).background(Color.gray.opacity(0.3)))
            g.scale = 2
            if let c = g.cgImage { try NSBitmapImageRep(cgImage: c).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: dir + "/looks.png")) }
        }
    }
}
