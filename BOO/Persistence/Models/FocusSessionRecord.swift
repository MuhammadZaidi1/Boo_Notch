import Foundation
import SwiftData

enum FocusSessionStatus: String, Codable {
    case running
    case paused
    case completed
    case interrupted
}

enum FocusSessionType: String, Codable {
    case focus
    case shortBreak
    case longBreak
}

enum PauseReason: String, Codable {
    case manual
    case breakTime
    case meeting
    case systemLock
    case sleep
}

@Model
final class FocusSessionRecord {
    @Attribute(.unique) var id: UUID
    var taskID: UUID?
    var startedAt: Date
    var endedAt: Date?
    var plannedDurationSeconds: Int
    var actualFocusSeconds: Int
    var statusRaw: String
    var sessionTypeRaw: String
    var pauseReasonRaw: String?
    var accumulatedBeforePause: Int
    var runningSince: Date?

    var status: FocusSessionStatus {
        get { FocusSessionStatus(rawValue: statusRaw) ?? .paused }
        set { statusRaw = newValue.rawValue }
    }

    var sessionType: FocusSessionType {
        get { FocusSessionType(rawValue: sessionTypeRaw) ?? .focus }
        set { sessionTypeRaw = newValue.rawValue }
    }

    var pauseReason: PauseReason? {
        get {
            guard let pauseReasonRaw else { return nil }
            return PauseReason(rawValue: pauseReasonRaw)
        }
        set { pauseReasonRaw = newValue?.rawValue }
    }

    init(
        taskID: UUID?,
        plannedDurationSeconds: Int,
        sessionType: FocusSessionType
    ) {
        self.id = UUID()
        self.taskID = taskID
        self.startedAt = Date()
        self.endedAt = nil
        self.plannedDurationSeconds = plannedDurationSeconds
        self.actualFocusSeconds = 0
        self.statusRaw = FocusSessionStatus.running.rawValue
        self.sessionTypeRaw = sessionType.rawValue
        self.pauseReasonRaw = nil
        self.accumulatedBeforePause = 0
        self.runningSince = Date()
    }
}
