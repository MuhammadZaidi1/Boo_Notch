import Foundation
import SwiftData
import Combine
import AppKit

enum TimerEngineState: Equatable {
    case idle
    case runningFocus
    case pausedManual
    case timedBreak(isLong: Bool)
    case completed
}

@MainActor
final class FocusTimerEngine: ObservableObject {
    private let modelContext: ModelContext
    private let taskService: TaskService
    private let preferences: AppPreferences

    /// The ticker runs only while time is actually passing; idle and paused timers cost no wakeups.
    @Published private(set) var state: TimerEngineState = .idle { didSet { updateTicker() } }
    @Published private(set) var displaySecondsRemaining: Int = 0
    @Published private(set) var displayElapsed: Int = 0
    @Published private(set) var completedFocusCount: Int = 0
    @Published private(set) var activeTaskID: UUID?

    private var currentSession: FocusSessionRecord?
    private var tickTimer: Timer?
    private var minutesObserver: AnyCancellable?
    var onStateChange: (() -> Void)?
    var onSessionCompleted: (() -> Void)?

    init(modelContext: ModelContext, taskService: TaskService, preferences: AppPreferences) {
        self.modelContext = modelContext
        self.taskService = taskService
        self.preferences = preferences
        recalculate()
        // With no ticker while idle, a changed focus length must reach the idle display directly.
        minutesObserver = preferences.$focusMinutes.dropFirst().sink { [weak self] m in
            guard let self, self.currentSession == nil else { return }
            self.setDisplay(remaining: m * 60, elapsed: 0)
        }
    }

    func restoreIfNeeded() {
        var descriptor = FetchDescriptor<FocusSessionRecord>(
            predicate: #Predicate { $0.statusRaw == "running" || $0.statusRaw == "paused" },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        guard let session = try? modelContext.fetch(descriptor).first else { return }
        // A session that never accumulated any time, or is over half a day old, is a leftover, not a timer to resume.
        if Date().timeIntervalSince(session.startedAt) > 12 * 3600 || (session.status == .paused && session.accumulatedBeforePause == 0) {
            session.status = .interrupted
            session.endedAt = Date()
            try? modelContext.save()
            return
        }
        currentSession = session
        activeTaskID = session.taskID
        recalculate()
        if session.status == .running {
            state = session.sessionType == .focus ? .runningFocus : .timedBreak(isLong: session.sessionType == .longBreak)
        } else {
            state = .pausedManual
        }
        onStateChange?()
    }

    func persist() {
        flushAccumulated()
        try? modelContext.save()
    }

    /// Start a Pomodoro session. Task is optional — timer and tasks are independent.
    func startFocus(for task: TaskItem? = nil) {
        // Close whatever was running or paused so a stale session never lingers behind the new one.
        if let old = currentSession {
            flushAccumulated()
            old.status = .interrupted
            old.endedAt = Date()
            currentSession = nil
        }
        if let task {
            taskService.setActiveFocus(task)
            activeTaskID = task.id
        } else {
            activeTaskID = nil
        }
        let planned = preferences.focusMinutes * 60
        let session = FocusSessionRecord(taskID: task?.id, plannedDurationSeconds: planned, sessionType: .focus)
        modelContext.insert(session)
        currentSession = session
        state = .runningFocus
        recalculate()
        try? modelContext.save()
        onStateChange?()
    }

    func pause(reason: PauseReason) {
        guard let session = currentSession, session.status == .running else { return }
        flushAccumulated()
        session.status = .paused
        session.pauseReason = reason
        session.runningSince = nil
        state = .pausedManual
        try? modelContext.save()
        onStateChange?()
    }

    func resume() {
        guard let session = currentSession, session.status == .paused else { return }
        session.status = .running
        session.runningSince = Date()
        session.pauseReason = nil
        state = session.sessionType == .focus ? .runningFocus : .timedBreak(isLong: session.sessionType == .longBreak)
        try? modelContext.save()
        onStateChange?()
    }

    func skip() {
        guard let session = currentSession else { return }
        flushAccumulated()
        session.status = .interrupted
        session.endedAt = Date()
        currentSession = nil
        state = .idle
        displaySecondsRemaining = preferences.focusMinutes * 60
        displayElapsed = 0
        try? modelContext.save()
        onStateChange?()
    }

    func reset(confirmLoss: Bool) {
        guard confirmLoss else { return }
        skip()
    }

    func startBreak(long: Bool) {
        flushAccumulated()
        if let session = currentSession, session.sessionType == .focus, session.status == .running || session.status == .paused {
            session.status = .paused
            session.pauseReason = .breakTime
            session.runningSince = nil
        }
        let minutes = long ? preferences.longBreakMinutes : preferences.shortBreakMinutes
        let breakSession = FocusSessionRecord(
            taskID: activeTaskID,
            plannedDurationSeconds: minutes * 60,
            sessionType: long ? .longBreak : .shortBreak
        )
        modelContext.insert(breakSession)
        currentSession = breakSession
        state = .timedBreak(isLong: long)
        recalculate()
        try? modelContext.save()
        onStateChange?()
    }

    func handleSystemPause(reason: PauseReason) {
        guard preferences.pauseOnLockSleep else { return }
        if case .runningFocus = state {
            pause(reason: reason)
        } else if case .timedBreak = state {
            pause(reason: reason)
        }
    }

    func handleMeetingPause() {
        if case .runningFocus = state {
            pause(reason: .meeting)
        }
    }

    private func updateTicker() {
        let running: Bool
        switch state {
        case .runningFocus, .timedBreak: running = true
        case .idle, .pausedManual, .completed: running = false
        }
        if !running { tickTimer?.invalidate(); tickTimer = nil; return }
        guard tickTimer == nil else { return }
        let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.recalculate() }
        }
        t.tolerance = 0.1 // lets the system coalesce wakeups; the display still updates every second
        RunLoop.main.add(t, forMode: .common)
        tickTimer = t
    }

    private func flushAccumulated() {
        guard let session = currentSession, session.sessionType == .focus,
              session.status == .running, let since = session.runningSince else { return }
        let delta = Int(Date().timeIntervalSince(since))
        session.accumulatedBeforePause += max(0, delta)
        session.actualFocusSeconds = session.accumulatedBeforePause
        session.runningSince = Date()
        if let taskID = session.taskID {
            // actualFocusSeconds is absolute; add only this flush delta to task
            taskService.addFocusSeconds(delta, to: taskID)
        }
    }

    private func recalculate() {
        guard let session = currentSession else {
            setDisplay(remaining: preferences.focusMinutes * 60, elapsed: 0)
            return
        }
        var elapsed = session.accumulatedBeforePause
        if session.status == .running, let since = session.runningSince {
            elapsed += max(0, Int(Date().timeIntervalSince(since)))
        }
        if session.sessionType == .focus {
            setDisplay(remaining: max(0, session.plannedDurationSeconds - elapsed), elapsed: elapsed)
            if session.status == .running && elapsed >= session.plannedDurationSeconds {
                completeCurrentSession()
            }
        } else {
            setDisplay(remaining: max(0, session.plannedDurationSeconds - elapsed), elapsed: elapsed)
            if session.status == .running && elapsed >= session.plannedDurationSeconds {
                completeBreak()
            }
        }
    }

    /// The ticker fires twice a second; publish only real changes so idle observers don't re-render.
    private func setDisplay(remaining: Int, elapsed: Int) {
        if displaySecondsRemaining != remaining { displaySecondsRemaining = remaining }
        if displayElapsed != elapsed { displayElapsed = elapsed }
    }

    private func completeCurrentSession() {
        guard let session = currentSession else { return }
        flushAccumulated()
        session.status = .completed
        session.endedAt = Date()
        session.actualFocusSeconds = session.accumulatedBeforePause
        completedFocusCount += 1
        currentSession = nil
        state = .idle // never leave a finished timer in a paused-looking state with no session behind it
        playCompletionSound(preferences.timerDoneSound)
        onSessionCompleted?()
        if preferences.autoStartBreak {
            let long = completedFocusCount % preferences.longBreakAfter == 0
            startBreak(long: long)
        }
        try? modelContext.save()
        onStateChange?()
    }

    private func completeBreak() {
        guard let session = currentSession else { return }
        session.status = .completed
        session.endedAt = Date()
        currentSession = nil
        state = .idle
        displaySecondsRemaining = preferences.focusMinutes * 60
        displayElapsed = 0
        playCompletionSound(preferences.breakDoneSound)
        if preferences.autoStartNextFocus {
            startFocus(for: taskService.activeTask)
        } else {
            onStateChange?()
        }
        try? modelContext.save()
    }

    /// Called from the one place a session ends (currentSession is cleared first), so it fires once per completion.
    private func playCompletionSound(_ name: String) {
        guard preferences.soundEffects else { return }
        BOOSound.play(name, volume: 1)
    }

    func formattedRemaining() -> String {
        let s = displaySecondsRemaining
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    func formattedElapsed() -> String {
        let s = displayElapsed
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}
