import Foundation
import AppKit
import Combine

enum MeetingUIState: Equatable {
    case none
    case upcoming(CalendarEventDTO, minutes: Int)
    case starting(CalendarEventDTO)
    case onCall(CalendarEventDTO)
}

@MainActor
final class MeetingStateCoordinator: ObservableObject {
    private let calendarSync: CalendarSyncService
    private let focusTimer: FocusTimerEngine
    private let companionStore: CompanionStore
    private let buddyPass: BuddyPassService
    private let preferences: AppPreferences
    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    @Published private(set) var uiState: MeetingUIState = .none
    private var activeJoinedKey: String?
    private var startingStale = false

    init(
        calendarSync: CalendarSyncService,
        focusTimer: FocusTimerEngine,
        companionStore: CompanionStore,
        buddyPass: BuddyPassService,
        preferences: AppPreferences
    ) {
        self.calendarSync = calendarSync
        self.focusTimer = focusTimer
        self.companionStore = companionStore
        self.buddyPass = buddyPass
        self.preferences = preferences
    }

    func start() {
        let t = Timer(timeInterval: 10, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        t.tolerance = 2
        RunLoop.main.add(t, forMode: .common)
        timer = t
        // Re-evaluate the moment the calendar changes, so a removed or moved event never lingers in the notch.
        calendarSync.$events.receive(on: RunLoop.main).sink { [weak self] _ in self?.tick() }.store(in: &cancellables)
        tick()
    }

    func tick() {
        guard preferences.isOn(.calendar) else {
            publish(.none)
            return
        }
        if let key = activeJoinedKey {
            if let event = calendarSync.events.first(where: { $0.dedupeKey == key }), event.endAt > Date() {
                publish(.onCall(event))
                return
            }
            endMeeting() // the meeting ended or was deleted
            return
        }
        guard let next = calendarSync.nextEvent else {
            publish(.none)
            return
        }
        let lead = TimeInterval(preferences.meetingLeadMinutes * 60)
        let untilStart = next.startAt.timeIntervalSinceNow
        if untilStart <= 0 && next.endAt > Date() {
            // Pause and switch mood once, as the meeting starts, not again on every tick.
            guard publish(.starting(next)) else {
                // "NOW" leaves the closed notch 10 minutes in; the state itself doesn't change then, so say so once.
                let stale = Date().timeIntervalSince(next.startAt) >= 600
                if stale != startingStale { startingStale = stale; objectWillChange.send() }
                return
            }
            startingStale = false
            focusTimer.handleMeetingPause()
            companionStore.enterMeeting()
        } else if untilStart > 0 && untilStart <= lead {
            publish(.upcoming(next, minutes: max(1, Int(untilStart / 60))))
        } else {
            publish(.upcoming(next, minutes: Int(untilStart / 60)))
            // Outside lead window still show next meeting in expanded card; collapsed only prioritizes in lead
        }
    }

    func join(_ event: CalendarEventDTO) {
        if let url = event.meetingURL {
            NSWorkspace.shared.open(url)
        } else {
            // OPEN CALENDAR fallback
            if let calURL = URL(string: "ical://") {
                NSWorkspace.shared.open(calURL)
            }
        }
        activeJoinedKey = event.dedupeKey
        focusTimer.handleMeetingPause()
        companionStore.enterMeeting()
        uiState = .onCall(event)
    }

    func markInMeeting(_ event: CalendarEventDTO) {
        activeJoinedKey = event.dedupeKey
        focusTimer.handleMeetingPause()
        companionStore.enterMeeting()
        uiState = .onCall(event)
    }

    func endMeeting() {
        if let key = activeJoinedKey {
            buddyPass.recordMeetingSurvived(eventKey: key)
        }
        activeJoinedKey = nil
        companionStore.endMeetingStretch()
        uiState = .none
        tick()
    }

    /// Publishes only a real change: an unchanged state every 10 s would redraw and re-fit the closed notch.
    @discardableResult private func publish(_ new: MeetingUIState) -> Bool {
        guard uiState != new else { return false }
        uiState = new
        return true
    }

    var collapsedPriorityMeeting: CalendarEventDTO? {
        guard preferences.isOn(.calendar) else { return nil }
        switch uiState {
        case .upcoming(let e, _):
            let until = e.startAt.timeIntervalSinceNow
            return until > 0 && until <= TimeInterval(preferences.meetingLeadMinutes * 60) ? e : nil
        case .starting(let e):
            return Date().timeIntervalSince(e.startAt) < 600 ? e : nil // "NOW" only for the first 10 minutes
        case .onCall(let e):
            return e
        case .none:
            return nil
        }
    }
}
