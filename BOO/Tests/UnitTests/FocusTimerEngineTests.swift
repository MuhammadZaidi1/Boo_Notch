import XCTest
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
}
