import XCTest
import SwiftData
@testable import BOO

@MainActor
final class FocusTimerEngineTests: XCTestCase {
    func testBreakDoesNotCountAsFocusTime() async throws {
        let persistence = PersistenceController(inMemory: true)
        let prefs = AppPreferences()
        prefs.focusMinutes = 25
        prefs.shortBreakMinutes = 5
        let tasks = TaskService(modelContext: persistence.mainContext)
        tasks.addTask(title: "Test")
        let engine = FocusTimerEngine(modelContext: persistence.mainContext, taskService: tasks, preferences: prefs)
        let task = try XCTUnwrap(tasks.openTasks.first)
        engine.startFocus(for: task)
        XCTAssertEqual(engine.state, .runningFocus)
        engine.startBreak(long: false)
        if case .timedBreak = engine.state {
            XCTAssertTrue(true)
        } else {
            XCTFail("Expected timed break")
        }
        // Break session type should not add to task focus when only break runs
        let before = task.totalFocusSeconds
        engine.skip()
        XCTAssertEqual(task.totalFocusSeconds, before)
    }

    func testPauseStopsRunningState() throws {
        let persistence = PersistenceController(inMemory: true)
        let prefs = AppPreferences()
        let tasks = TaskService(modelContext: persistence.mainContext)
        tasks.addTask(title: "A")
        let engine = FocusTimerEngine(modelContext: persistence.mainContext, taskService: tasks, preferences: prefs)
        let task = try XCTUnwrap(tasks.openTasks.first)
        engine.startFocus(for: task)
        engine.pause(reason: .manual)
        XCTAssertEqual(engine.state, .pausedManual)
    }

    private func makeEngine() -> (FocusTimerEngine, PersistenceController) {
        let persistence = PersistenceController(inMemory: true)
        let prefs = AppPreferences()
        prefs.soundEffects = false
        prefs.autoStartBreak = false
        prefs.autoStartNextFocus = false
        let tasks = TaskService(modelContext: persistence.mainContext)
        return (FocusTimerEngine(modelContext: persistence.mainContext, taskService: tasks, preferences: prefs), persistence)
    }

    /// A finished break used to leave the state "paused" with no session behind it, so Start did nothing.
    func testTimerRestartsAfterBreakCompletes() async throws {
        let (engine, persistence) = makeEngine()
        engine.startBreak(long: false)
        let record = try XCTUnwrap(try persistence.mainContext.fetch(FetchDescriptor<FocusSessionRecord>()).first)
        record.plannedDurationSeconds = 0 // the 0.5s ticker completes it
        try await Task.sleep(for: .seconds(1.2))
        XCTAssertEqual(engine.state, .idle)
        engine.startFocus(for: nil)
        XCTAssertEqual(engine.state, .runningFocus)
    }

    func testResetReturnsToIdleAndStartWorksAgain() {
        let (engine, persistence) = makeEngine()
        defer { withExtendedLifetime(persistence) {} } // the container must outlive the engine's context
        engine.startFocus(for: nil)
        engine.pause(reason: .manual)
        engine.reset(confirmLoss: true)
        XCTAssertEqual(engine.state, .idle)
        engine.startFocus(for: nil)
        XCTAssertEqual(engine.state, .runningFocus)
        engine.pause(reason: .manual)
        engine.resume()
        XCTAssertEqual(engine.state, .runningFocus)
    }
}
