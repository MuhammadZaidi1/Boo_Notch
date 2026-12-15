import Foundation
import AppKit

/// Direct Google Calendar OAuth adapter.
/// Requires `BOO_GOOGLE_CLIENT_ID` (and optional secret) in environment or Keychain config accounts.
@MainActor
final class GoogleCalendarProvider: CalendarProvider {
    let providerID = "google-oauth"
    private let keychain: KeychainStore
    private let tokenAccount = "google.oauth.refresh"
    private let accessAccount = "google.oauth.access"

    init(keychain: KeychainStore) {
        self.keychain = keychain
    }

    var clientID: String? {
        ProcessInfo.processInfo.environment["BOO_GOOGLE_CLIENT_ID"]
            ?? keychain.getOptional(account: "google.oauth.clientID")
    }

    func connectionStatus() async -> String {
        if keychain.getOptional(account: tokenAccount) != nil { return "connected" }
        if clientID == nil { return "needsClientConfig" }
        return "disconnected"
    }

    func listCalendars() async throws -> [CalendarSourceInfo] {
        [] // Populated after successful OAuth + calendarList.list
    }

    func fetchEvents(from: Date, to: Date) async throws -> [CalendarEventDTO] {
        guard let access = try await validAccessToken() else { return [] }
        // Minimal primary calendar events.list
        let formatter = ISO8601DateFormatter()
        var comps = URLComponents(string: "https://www.googleapis.com/calendar/v3/calendars/primary/events")!
        comps.queryItems = [
            URLQueryItem(name: "timeMin", value: formatter.string(from: from)),
            URLQueryItem(name: "timeMax", value: formatter.string(from: to)),
            URLQueryItem(name: "singleEvents", value: "true"),
            URLQueryItem(name: "orderBy", value: "startTime")
        ]
        var request = URLRequest(url: comps.url!)
        request.setValue("Bearer \(access)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return [] }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = json["items"] as? [[String: Any]] else { return [] }
        return items.compactMap { item in
            guard let id = item["id"] as? String,
                  let start = item["start"] as? [String: Any],
                  let end = item["end"] as? [String: Any] else { return nil }
            let summary = (item["summary"] as? String) ?? "Untitled"
            let startDate = parseGoogleDate(start) ?? Date()
            let endDate = parseGoogleDate(end) ?? startDate
            let hangout = item["hangoutLink"] as? String
            let confURL = ((item["conferenceData"] as? [String: Any])?["entryPoints"] as? [[String: Any]])?
                .first(where: { ($0["entryPointType"] as? String) == "video" })?["uri"] as? String
            let urlString = hangout ?? confURL
            return CalendarEventDTO(
                dedupeKey: "gcal:\(id):\(startDate.timeIntervalSince1970)",
                eventID: id,
                calendarID: "primary",
                source: "google-oauth",
                title: summary,
                startAt: startDate,
                endAt: endDate,
                isAllDay: start["date"] != nil,
                meetingURL: urlString.flatMap(URL.init(string:)),
                location: item["location"] as? String
            )
        }
    }

    func beginOAuth() {
        guard let clientID else {
            NSLog("BOO: Set BOO_GOOGLE_CLIENT_ID or store google.oauth.clientID in Keychain to connect Google.")
            return
        }
        // Loopback OAuth for installed apps (no client secret required for some desktop clients)
        let redirect = "http://127.0.0.1:42813/oauth"
        var comps = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        comps.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirect),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "https://www.googleapis.com/auth/calendar.readonly"),
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "prompt", value: "consent")
        ]
        if let url = comps.url {
            NSWorkspace.shared.open(url)
        }
        // Full code exchange requires a short-lived local HTTP listener — scaffolded for config-ready builds.
    }

    func storeRefreshToken(_ token: String) throws {
        try keychain.set(token, account: tokenAccount)
    }

    func disconnect() throws {
        try keychain.delete(account: tokenAccount)
        try keychain.delete(account: accessAccount)
    }

    private func validAccessToken() async throws -> String? {
        if let access = keychain.getOptional(account: accessAccount) { return access }
        return nil
    }

    private func parseGoogleDate(_ dict: [String: Any]) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let dt = dict["dateTime"] as? String {
            return formatter.date(from: dt) ?? ISO8601DateFormatter().date(from: dt)
        }
        if let d = dict["date"] as? String {
            let df = DateFormatter()
            df.dateFormat = "yyyy-MM-dd"
            df.timeZone = TimeZone(secondsFromGMT: 0)
            return df.date(from: d)
        }
        return nil
    }
}
