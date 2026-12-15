import Foundation

@MainActor
final class ICalendarFeedProvider: CalendarProvider {
    let providerID = "ics"
    private let keychain: KeychainStore
    private let account = "calendar.ics.feedURL"

    init(keychain: KeychainStore) {
        self.keychain = keychain
    }

    func connectionStatus() async -> String {
        keychain.getOptional(account: account) != nil ? "connected" : "disconnected"
    }

    func setFeedURL(_ urlString: String) throws {
        guard let url = URL(string: urlString),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            throw URLError(.badURL)
        }
        try keychain.set(urlString, account: account)
    }

    func removeFeed() throws {
        try keychain.delete(account: account)
    }

    func listCalendars() async throws -> [CalendarSourceInfo] {
        if keychain.getOptional(account: account) != nil {
            return [CalendarSourceInfo(id: "ics-feed", title: "Private iCal Feed", sourceLabel: "ICS", isEnabled: true)]
        }
        return []
    }

    func fetchEvents(from: Date, to: Date) async throws -> [CalendarEventDTO] {
        guard let urlString = keychain.getOptional(account: account),
              let url = URL(string: urlString) else { return [] }
        let (data, _) = try await URLSession.shared.data(from: url)
        guard let text = String(data: data, encoding: .utf8) else { return [] }
        return ICalParser.parse(text: text, rangeStart: from, rangeEnd: to)
    }
}

enum ICalParser {
    static func parse(text: String, rangeStart: Date, rangeEnd: Date) -> [CalendarEventDTO] {
        let blocks = text.components(separatedBy: "BEGIN:VEVENT")
        var events: [CalendarEventDTO] = []
        for block in blocks.dropFirst() {
            let body = block.components(separatedBy: "END:VEVENT").first ?? block
            let uid = value("UID", in: body) ?? UUID().uuidString
            let summary = value("SUMMARY", in: body) ?? "Untitled"
            guard let dtStart = parseDate(value("DTSTART", in: body)),
                  let dtEnd = parseDate(value("DTEND", in: body)) ?? Optional(dtStart.addingTimeInterval(3600)) else { continue }
            if dtEnd < rangeStart || dtStart > rangeEnd { continue }
            let url = value("URL", in: body).flatMap(URL.init(string:))
            events.append(
                CalendarEventDTO(
                    dedupeKey: "ics:\(uid):\(dtStart.timeIntervalSince1970)",
                    eventID: uid,
                    calendarID: "ics-feed",
                    source: "ics",
                    title: summary,
                    startAt: dtStart,
                    endAt: dtEnd,
                    isAllDay: value("DTSTART", in: body)?.count == 8,
                    meetingURL: url,
                    location: value("LOCATION", in: body)
                )
            )
        }
        return events
    }

    private static func value(_ key: String, in body: String) -> String? {
        for line in body.components(separatedBy: .newlines) {
            if line.hasPrefix("\(key):") || line.hasPrefix("\(key);") {
                if let idx = line.firstIndex(of: ":") {
                    return String(line[line.index(after: idx)...]).trimmingCharacters(in: .whitespaces)
                }
            }
        }
        return nil
    }

    private static func parseDate(_ raw: String?) -> Date? {
        guard var raw else { return nil }
        raw = raw.replacingOccurrences(of: "Z", with: "")
        let formats = ["yyyyMMdd'T'HHmmss", "yyyyMMdd"]
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(secondsFromGMT: 0)
        for f in formats {
            df.dateFormat = f
            if let d = df.date(from: String(raw.prefix(f.replacingOccurrences(of: "'T'", with: "T").count > 15 ? 15 : raw.count))) {
                return d
            }
            if let d = df.date(from: raw) { return d }
        }
        return nil
    }
}
