import Foundation
import SwiftData
import Combine

@MainActor
final class CompanionStore: ObservableObject {
    private let modelContext: ModelContext
    @Published private(set) var profile: CompanionProfile?
    @Published var animationFrame: Int = 0
    private var animTimer: Timer?

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func ensureProfile() {
        var descriptor = FetchDescriptor<CompanionProfile>()
        descriptor.fetchLimit = 1
        if let existing = try? modelContext.fetch(descriptor).first {
            profile = existing
        } else {
            let p = CompanionProfile()
            modelContext.insert(p)
            try? modelContext.save()
            profile = p
        }
        startIdleAnimation()
        applyHolidayOutfitIfNeeded()
    }

    func setName(_ name: String) {
        profile?.name = name
        save()
    }

    func setAppearance(_ id: String) {
        profile?.appearanceID = id
        save()
        objectWillChange.send()
    }

    func setMood(_ mood: CompanionMood) {
        profile?.mood = mood
        save()
        objectWillChange.send()
    }

    func setOutfit(_ outfit: HolidayOutfit) {
        profile?.outfit = outfit
        save()
        objectWillChange.send()
    }

    func quietHunger(for minutes: Int) {
        profile?.hungerQuietUntil = Date().addingTimeInterval(TimeInterval(minutes * 60))
        save()
    }

    func markFed() {
        profile?.lastFedAt = Date()
        profile?.mood = .fed
        save()
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            if self?.profile?.mood == .fed {
                self?.setMood(.idle)
            }
        }
    }

    func syncWithTimer(_ engine: FocusTimerEngine?) {
        guard let engine else { return }
        switch engine.state {
        case .runningFocus:
            setMood(.focusing)
        case .pausedManual:
            setMood(.resting)
        case .timedBreak:
            setMood(.timedBreak)
        case .idle, .completed:
            if profile?.mood == .meeting { return }
            evaluateHunger()
        }
    }

    func enterMeeting() {
        setMood(.meeting)
    }

    func endMeetingStretch() {
        setMood(.stretch)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            self?.setMood(.idle)
        }
    }

    private func evaluateHunger() {
        guard let profile else { return }
        if let quiet = profile.hungerQuietUntil, quiet > Date() {
            setMood(.idle)
            return
        }
        let cal = Calendar.current
        if let last = profile.lastFedAt, cal.isDateInToday(last) {
            setMood(.idle)
        } else {
            setMood(.hungry)
        }
    }

    func applyHolidayOutfitIfNeeded(preferencesHolidayEnabled: Bool = false) {
        guard preferencesHolidayEnabled, let profile else { return }
        if profile.outfit != .none { return }
        if let auto = HolidayCalendar.currentOutfit(on: Date()) {
            profile.outfit = auto
            save()
        }
    }

    private func startIdleAnimation() {
        animTimer?.invalidate()
        animTimer = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.animationFrame = ((self?.animationFrame ?? 0) + 1) % 4
            }
        }
    }

    private func save() {
        try? modelContext.save()
        objectWillChange.send()
    }

    var buddyNumberLabel: String {
        let n = profile?.buddyNumber ?? 0
        return String(format: "N° %04d", n)
    }

    var daysTogether: Int {
        guard let adopted = profile?.adoptedAt else { return 1 }
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: adopted), to: Calendar.current.startOfDay(for: Date())).day ?? 0
        return max(1, days + 1)
    }
}

enum HolidayCalendar {
    static func currentOutfit(on date: Date) -> HolidayOutfit? {
        let cal = Calendar.current
        let month = cal.component(.month, from: date)
        let day = cal.component(.day, from: date)
        if month == 10 && day >= 25 { return .halloween }
        if month == 12 && day >= 20 { return .winter }
        if month == 1 && day <= 2 { return .newYear }
        // Eid: approximate via Islamic calendar when available
        if let islamic = Calendar(identifier: .islamicUmmAlQura) as Calendar? {
            let m = islamic.component(.month, from: date)
            let d = islamic.component(.day, from: date)
            // Shawwal 1 (Eid al-Fitr) or Dhu al-Hijjah 10 (Eid al-Adha)
            if (m == 10 && d <= 3) || (m == 12 && d >= 10 && d <= 13) {
                return .eid
            }
        }
        return nil
    }
}
