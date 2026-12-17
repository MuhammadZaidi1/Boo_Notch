import Foundation
import IOKit.pwr_mgt
import Combine

@MainActor
final class KeepAwakeManager: ObservableObject {
    private let preferences: AppPreferences
    @Published private(set) var isActive = false
    @Published private(set) var endsAt: Date?
    @Published private(set) var statusText = "Your Mac sleeps as usual"
    @Published var selectedHours: Double = 4

    private var assertionID: IOPMAssertionID = 0
    private var timer: Timer?

    /// Honest limitation shown in UI.
    static let lidClosedLimitation = """
    Closed-lid awake on Apple Silicon typically requires clamshell mode (power connected, often an external display). \
    BOO can assert idle/display sleep prevention while the session is open, but cannot override firmware lid-sleep.
    """

    init(preferences: AppPreferences) {
        self.preferences = preferences
    }

    func start(durationHours: Double? = nil) {
        stop()
        let hours = durationHours ?? selectedHours
        let seconds = hours * 3600
        endsAt = Date().addingTimeInterval(seconds)
        let assertionName = "BOO Keep Awake" as CFString
        let type: CFString = preferences.keepScreenOn
            ? kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString
            : kIOPMAssertionTypePreventUserIdleSystemSleep as CFString
        let status = IOPMAssertionCreateWithName(type, IOPMAssertionLevel(kIOPMAssertionLevelOn), assertionName, &assertionID)
        isActive = status == kIOReturnSuccess
        statusText = isActive ? "Keep Awake on until \(endsAt.map { Self.fmt.string(from: $0) } ?? "?")" : "Failed to create power assertion"
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let ends = self.endsAt else { return }
                if Date() >= ends { self.stop() }
            }
        }
    }

    /// Re-applies the assertion type when "Keep the screen on" changes mid-session.
    func refreshAssertion() {
        guard isActive, let ends = endsAt else { return }
        start(durationHours: max(0.01, ends.timeIntervalSinceNow / 3600))
    }

    func stop() {
        if assertionID != 0 {
            IOPMAssertionRelease(assertionID)
            assertionID = 0
        }
        timer?.invalidate()
        timer = nil
        isActive = false
        endsAt = nil
        statusText = "Your Mac sleeps as usual"
    }

    func handleFocusState(_ state: TimerEngineState) {
        guard preferences.keepAwakeDuringFocus else { return }
        if case .runningFocus = state {
            if !isActive { start(durationHours: Double(preferences.focusMinutes) / 60.0 + 0.1) }
        }
    }

    private static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.timeStyle = .short
        return f
    }()
}
