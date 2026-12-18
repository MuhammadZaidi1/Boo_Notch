import AppKit
import Carbon
import Combine

/// The global shortcut that toggles the notch. A system hotkey (RegisterEventHotKey) fires from any app without
/// Accessibility permission; the old global key monitor needed that permission, so it only worked inside BOO.
@MainActor
final class HotkeyManager {
    var onToggle: (() -> Void)?
    private let preferences: AppPreferences
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var observer: AnyCancellable?

    init(preferences: AppPreferences) {
        self.preferences = preferences
        // A new shortcut from Settings, or the feature switched on/off, takes effect at once.
        observer = preferences.$globalHotkeyKeyCode.combineLatest(preferences.$globalHotkeyModifiers, preferences.$disabledFeatures)
            .dropFirst()
            .sink { [weak self] _ in DispatchQueue.main.async { self?.register() } } // Published fires before the value is stored
    }

    /// Registers the shortcut from preferences. False when macOS refused it (another app already holds it).
    @discardableResult func register() -> Bool {
        unregister()
        guard preferences.isOn(.hotkey) else { return true }
        if handler == nil {
            var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, _, userData in
                guard let userData else { return noErr }
                let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
                MainActor.assumeIsolated { manager.onToggle?() } // hotkey events arrive on the main run loop
                return noErr
            }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
        }
        let status = RegisterEventHotKey(UInt32(preferences.globalHotkeyKeyCode), Self.carbonModifiers(preferences.globalHotkeyModifiers),
                                         EventHotKeyID(signature: 0x424F4F21 /* BOO! */, id: 1), GetApplicationEventTarget(), 0, &hotKey)
        return status == noErr
    }

    func unregister() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        hotKey = nil
    }

    /// NSEvent modifier flags as Carbon hotkey modifiers; none falls back to the default ⌃⌥.
    nonisolated static func carbonModifiers(_ raw: UInt) -> UInt32 {
        let flags = NSEvent.ModifierFlags(rawValue: raw)
        var mods: UInt32 = 0
        if flags.contains(.command) { mods |= UInt32(cmdKey) }
        if flags.contains(.control) { mods |= UInt32(controlKey) }
        if flags.contains(.option) { mods |= UInt32(optionKey) }
        if flags.contains(.shift) { mods |= UInt32(shiftKey) }
        return mods == 0 ? UInt32(controlKey | optionKey) : mods
    }

    /// "⌃⌥B"-style label for a shortcut, from the key the user pressed.
    static func label(for event: NSEvent) -> String {
        let f = event.modifierFlags
        let mods = (f.contains(.control) ? "⌃" : "") + (f.contains(.option) ? "⌥" : "") + (f.contains(.shift) ? "⇧" : "") + (f.contains(.command) ? "⌘" : "")
        let named: [UInt16: String] = [49: "Space", 36: "↩", 48: "⇥", 51: "⌫", 123: "←", 124: "→", 125: "↓", 126: "↑",
                                       122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8",
                                       101: "F9", 109: "F10", 103: "F11", 111: "F12"]
        let key = named[event.keyCode] ?? event.charactersIgnoringModifiers?.uppercased() ?? "Key \(event.keyCode)"
        return mods + key
    }
}
