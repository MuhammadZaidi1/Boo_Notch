import Foundation
import Combine

@MainActor
final class CalendarSyncService: ObservableObject {
    private let keychain: KeychainStore
    private let preferences: AppPreferences
    let apple: AppleCalendarProvider
    let google: GoogleCalendarProvider
    let ics: ICalendarFeedProvider
    let reminders: RemindersProvider

    @Published private(set) var events: [CalendarEventDTO] = []
    @Published private(set) var lastRefresh: Date?
    @Published var statusMessage: String = "Calendars optional"

    init(keychain: KeychainStore, preferences: AppPreferences) {
        self.keychain = keychain
        self.preferences = preferences
        self.apple = AppleCalendarProvider()
        self.google = GoogleCalendarProvider(keychain: keychain)
        self.ics = ICalendarFeedProvider(keychain: keychain)
        self.reminders = RemindersProvider()
    }

    func refreshIfAuthorized() async {
        let from = Date()
        let to = Calendar.current.date(byAdding: .day, value: 14, to: from) ?? from.addingTimeInterval(14 * 86400)
        var all: [CalendarEventDTO] = []

        if await apple.connectionStatus() == "connected" {
            if let ek = try? await apple.fetchEvents(from: from, to: to) {
                all.append(contentsOf: ek)
            }
        }
        if await google.connectionStatus() == "connected" {
            if let g = try? await google.fetchEvents(from: from, to: to) {
                all.append(contentsOf: g)
            }
        }
        if await ics.connectionStatus() == "connected" {
            if let i = try? await ics.fetchEvents(from: from, to: to) {
                all.append(contentsOf: i)
            }
        }

        events = Self.deduplicate(all)
            .filter { preferences.enabledCalendarIDs.isEmpty || preferences.enabledCalendarIDs.contains($0.calendarID) }
            .sorted { $0.startAt < $1.startAt }
        lastRefresh = Date()
        statusMessage = events.isEmpty ? "No upcoming events" : "\(events.count) events (2 weeks)"
    }

    var nextEvent: CalendarEventDTO? {
        let now = Date()
        return events.first { $0.endAt > now && !$0.isAllDay }
    }

    static func deduplicate(_ events: [CalendarEventDTO]) -> [CalendarEventDTO] {
        var seen = Set<String>()
        var result: [CalendarEventDTO] = []
        for e in events {
            let fuzzy = "\(e.title.lowercased())|\(Int(e.startAt.timeIntervalSince1970))|\(Int(e.endAt.timeIntervalSince1970))"
            if seen.contains(e.dedupeKey) || seen.contains(fuzzy) { continue }
            seen.insert(e.dedupeKey)
            seen.insert(fuzzy)
            result.append(e)
        }
        return result
    }

    func connectApple() async {
        _ = await apple.requestAccess()
        await refreshIfAuthorized()
    }

    func connectGoogle() {
        google.beginOAuth()
    }

    func setICSFeed(_ url: String) async {
        try? ics.setFeedURL(url)
        await refreshIfAuthorized()
    }
}
