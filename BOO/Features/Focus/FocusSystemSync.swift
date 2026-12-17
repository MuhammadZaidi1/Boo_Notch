import AppKit
import Foundation
import Intents

/// Turns the built-in Do Not Disturb on while a focus timer runs, and off when it stops.
///
/// macOS has no public API for an app to set a Focus. Instead BOO writes two Shortcuts itself,
/// "BOO DND On" and "BOO DND Off", each with a Set Focus action for Do Not Disturb, signs them with
/// Apple's `shortcuts sign`, and opens them. macOS then asks the user to click Add once for each
/// (an app cannot add a shortcut silently). Focus is shared across Apple devices by default, so the
/// iPhone follows the Mac.
/// Reading the current state uses INFocusStatusCenter (public, read-only).
@MainActor
final class FocusSystemSync: ObservableObject {
    static let onShortcut = "BOO DND On"
    static let offShortcut = "BOO DND Off"
    private static let weEnabledKey = "boo.dndWeEnabled"
    /// Versioned: bump it when the shortcut content or names change, so each install is asked for once, not on every launch.
    private static let installRequestedKey = "boo.dndShortcutsRequested.v2"

    private let preferences: AppPreferences
    /// True only while DND is on because this app turned it on. Persisted so a crash can be undone on next launch.
    private var weEnabledDND: Bool {
        get { UserDefaults.standard.bool(forKey: Self.weEnabledKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.weEnabledKey) }
    }
    /// Serialises start/stop so a quick pause-resume never runs the two Shortcuts at once.
    private var queue: Task<Void, Never>?

    @Published private(set) var setupText = "Not checked yet"

    init(preferences: AppPreferences) {
        self.preferences = preferences
    }

    /// Called on every timer state change, from DependencyContainer.
    func handleFocusState(_ state: TimerEngineState) {
        guard preferences.focusDNDSync else { return }
        if case .runningFocus = state {
            enqueue { await self.startDND() }
        } else {
            enqueue { await self.stopDND() }
        }
    }

    /// Crash or quit recovery: if the last run turned DND on and never turned it off, turn it off now.
    func recoverIfNeeded() {
        guard weEnabledDND else { return }
        enqueue { await self.stopDND() }
    }

    /// Quit path: run the Off shortcut and wait for it, so the app does not exit with DND still on.
    func stopSynchronously() {
        guard weEnabledDND else { return }
        let done = DispatchSemaphore(value: 0)
        Task.detached {
            _ = await Self.runShortcut(Self.offShortcut)
            done.signal()
        }
        _ = done.wait(timeout: .now() + 5)
        weEnabledDND = false
    }

    /// First launch with the feature on: write and open the shortcuts once, if they are missing.
    func setUpIfNeeded() async {
        guard preferences.focusDNDSync else { return }
        guard !(await Self.shortcutsInstalled()) else { return }
        guard !UserDefaults.standard.bool(forKey: Self.installRequestedKey) else { return }
        UserDefaults.standard.set(true, forKey: Self.installRequestedKey)
        await installShortcuts()
    }

    /// Writes, signs and opens both shortcuts. Each opens in Shortcuts with an "Add" prompt.
    func installShortcuts() async {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("BOO-Shortcuts", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        // The shortcut's name comes from its file name, so the signed file must be named exactly "<name>.shortcut".
        let unsignedDir = dir.appendingPathComponent("unsigned", isDirectory: true)
        let signedDir = dir.appendingPathComponent("signed", isDirectory: true)
        try? FileManager.default.createDirectory(at: unsignedDir, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: signedDir, withIntermediateDirectories: true)
        for (name, enabled) in [(Self.onShortcut, true), (Self.offShortcut, false)] {
            guard let data = Self.workflowData(enabled: enabled) else { continue }
            let unsigned = unsignedDir.appendingPathComponent("\(name).shortcut")
            let signed = signedDir.appendingPathComponent("\(name).shortcut")
            guard (try? data.write(to: unsigned)) != nil else { continue }
            try? FileManager.default.removeItem(at: signed)
            let (code, _) = await Self.runTool(["sign", "-m", "people-who-know-me", "-i", unsigned.path, "-o", signed.path])
            if code == 0 {
                NSWorkspace.shared.open(signed)
                // Give Shortcuts time to show this import before the next one, or the second can be dropped.
                try? await Task.sleep(nanoseconds: 3_000_000_000)
            }
        }
        refreshSetup()
    }

    /// The Shortcut file: one Set Focus action for the built-in Do Not Disturb, turned on or off.
    private static func workflowData(enabled: Bool) -> Data? {
        let workflow: [String: Any] = [
            "WFWorkflowMinimumClientVersion": 900,
            "WFWorkflowMinimumClientVersionString": "900",
            "WFWorkflowClientVersion": "2700",
            "WFWorkflowIcon": ["WFWorkflowIconStartColor": 4282601983, "WFWorkflowIconGlyphNumber": 59511],
            "WFWorkflowInputContentItemClasses": [String](),
            "WFWorkflowOutputContentItemClasses": [String](),
            "WFWorkflowTypes": [String](),
            "WFWorkflowActions": [
                [
                    "WFWorkflowActionIdentifier": "is.workflow.actions.dnd.set",
                    "WFWorkflowActionParameters": ["Enabled": enabled ? 1 : 0],
                ] as [String: Any],
            ],
        ]
        return try? PropertyListSerialization.data(fromPropertyList: workflow, format: .xml, options: 0)
    }

    /// Re-checks the Shortcuts and the Focus read, for the Settings status row.
    func refreshSetup() {
        enqueue {
            let installed = await Self.shortcutsInstalled()
            let read = await self.readFocusOn()
            self.setupText = Self.describe(installed: installed, focusRead: read)
        }
    }

    // MARK: - Transitions (run in order)

    private func startDND() async {
        guard !weEnabledDND else { return }
        // A Focus the user already had on is theirs: do not touch it, and do not turn it off at the end.
        if await readFocusOn() == true { return }
        guard await Self.runShortcut(Self.onShortcut) else { return }
        weEnabledDND = true
    }

    private func stopDND() async {
        guard weEnabledDND else { return }
        // Clear the flag first: if the Shortcut fails, we will not keep retrying forever.
        weEnabledDND = false
        _ = await Self.runShortcut(Self.offShortcut)
    }

    private func enqueue(_ op: @escaping @MainActor () async -> Void) {
        let previous = queue
        queue = Task { @MainActor in
            await previous?.value
            await op()
        }
    }

    /// Opens the Focus pane so the user can turn on "Share across devices". macOS has no public API to set it.
    func openFocusSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.Focus-Settings.extension") else { return }
        if !NSWorkspace.shared.open(url) {
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/System Settings.app"))
        }
    }

    // MARK: - Focus status (public, read-only)

    /// nil when the user has not allowed BOO to read Focus status, or the value is unavailable.
    private func readFocusOn() async -> Bool? {
        let status = await INFocusStatusCenter.default.requestAuthorization()
        guard status == .authorized else { return nil }
        return INFocusStatusCenter.default.focusStatus.isFocused
    }

    private static func describe(installed: Bool, focusRead: Bool?) -> String {
        let shortcuts = installed ? "Shortcuts ready" : "Shortcuts not added yet: click Add in the Shortcuts window"
        let read: String
        switch focusRead {
        case .some(true): read = "Focus read: on"
        case .some(false): read = "Focus read: off"
        case .none: read = "Focus read: not allowed (BOO can't tell if you already had Focus on)"
        }
        return "\(shortcuts) · \(read)"
    }

    // MARK: - Shortcuts CLI

    private static func shortcutsInstalled() async -> Bool {
        let (code, output) = await runTool(["list"])
        guard code == 0 else { return false }
        let names = output.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        return names.contains(onShortcut) && names.contains(offShortcut)
    }

    private nonisolated static func runShortcut(_ name: String) async -> Bool {
        let (code, _) = await runTool(["run", name])
        return code == 0
    }

    /// Runs /usr/bin/shortcuts off the main thread and returns the exit code and stdout.
    private nonisolated static func runTool(_ args: [String]) async -> (Int32, String) {
        await withCheckedContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            process.arguments = args
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            process.terminationHandler = { p in
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                continuation.resume(returning: (p.terminationStatus, String(decoding: data, as: UTF8.self)))
            }
            do {
                try process.run()
            } catch {
                continuation.resume(returning: (-1, ""))
            }
        }
    }
}
