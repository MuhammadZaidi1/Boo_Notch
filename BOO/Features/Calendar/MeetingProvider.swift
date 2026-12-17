import Foundation

/// Recognises the call service behind a meeting link, so the reminder can say "Join Zoom" / "Join Meet".
enum MeetingProvider {
    case zoom, meet, teams, faceTime, webex, other

    init(url: URL) {
        let host = (url.host ?? "").lowercased()
        func isHost(_ d: String) -> Bool { host == d || host.hasSuffix("." + d) }
        if isHost("zoom.us") || isHost("zoomgov.com") { self = .zoom }
        else if isHost("meet.google.com") { self = .meet }
        else if isHost("teams.microsoft.com") || isHost("teams.live.com") { self = .teams }
        else if isHost("facetime.apple.com") { self = .faceTime }
        else if isHost("webex.com") { self = .webex }
        else { self = .other }
    }

    var joinLabel: String {
        switch self {
        case .zoom: return "Join Zoom"
        case .meet: return "Join Meet"
        case .teams: return "Join Teams"
        case .faceTime: return "Join FaceTime"
        case .webex: return "Join Webex"
        case .other: return "Join"
        }
    }

    /// The call link inside free text (event URL, location, notes): a known provider wins over any other
    /// link, so a Zoom link is found even when notes start with an agenda URL.
    static func bestURL(in text: String) -> URL? {
        guard let regex = try? NSRegularExpression(pattern: #"https?://[^\s<>\"]+"#) else { return nil }
        let urls = regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
            .compactMap { Range($0.range, in: text) }
            .compactMap { URL(string: String(text[$0])) }
        return urls.first { MeetingProvider(url: $0) != .other } ?? urls.first
    }
}
