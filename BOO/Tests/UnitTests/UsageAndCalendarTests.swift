import XCTest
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
}
