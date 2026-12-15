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

    @Published private(set) var uiState: MeetingUIState = .none
    private var activeJoinedKey: String?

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
        timer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        tick()
    }

    func tick() {
        if let key = activeJoinedKey,
           let event = calendarSync.events.first(where: { $0.dedupeKey == key }) {
            uiState = .onCall(event)
            return
        }
        guard let next = calendarSync.nextEvent else {
            uiState = .none
            return
        }
        let lead = TimeInterval(preferences.meetingLeadMinutes * 60)
        let untilStart = next.startAt.timeIntervalSinceNow
        if untilStart <= 0 && next.endAt > Date() {
            uiState = .starting(next)
            focusTimer.handleMeetingPause()
            companionStore.enterMeeting()
        } else if untilStart > 0 && untilStart <= lead {
            uiState = .upcoming(next, minutes: max(1, Int(untilStart / 60)))
        } else {
            uiState = .upcoming(next, minutes: Int(untilStart / 60))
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

    var collapsedPriorityMeeting: CalendarEventDTO? {
        switch uiState {
        case .upcoming(let e, let minutes):
            return minutes <= preferences.meetingLeadMinutes ? e : nil
        case .starting(let e), .onCall(let e):
            return e
        case .none:
            return nil
        }
    }
}
