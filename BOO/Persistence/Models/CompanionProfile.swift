import Foundation
import SwiftData

enum CompanionMood: String, Codable, CaseIterable {
    case idle
    case focusing
    case resting
    case timedBreak
    case fed
    case meeting
    case stretch
    case hungry
    case offline
}

enum HolidayOutfit: String, Codable, CaseIterable {
    case none
    case halloween
    case winter
    case newYear
    case eid
    case crown
    case shades
    case bow
}

@Model
final class CompanionProfile {
    @Attribute(.unique) var id: UUID
    var name: String
    var buddyNumber: Int
    var adoptedAt: Date
    var appearanceID: String
    var moodRaw: String
    var outfitRaw: String
    var lastFedAt: Date?
    var hungerQuietUntil: Date?

    var mood: CompanionMood {
        get { CompanionMood(rawValue: moodRaw) ?? .idle }
        set { moodRaw = newValue.rawValue }
    }

    var outfit: HolidayOutfit {
        get { HolidayOutfit(rawValue: outfitRaw) ?? .none }
        set { outfitRaw = newValue.rawValue }
    }

    init(
        name: String = "BOO",
        buddyNumber: Int = Int.random(in: 1...9999),
        appearanceID: String = "default"
    ) {
        self.id = UUID()
        self.name = name
        self.buddyNumber = buddyNumber
        self.adoptedAt = Date()
        self.appearanceID = appearanceID
        self.moodRaw = CompanionMood.idle.rawValue
        self.outfitRaw = HolidayOutfit.none.rawValue
        self.lastFedAt = nil
        self.hungerQuietUntil = nil
    }
}
