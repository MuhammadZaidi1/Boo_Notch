import AppKit

@MainActor
final class HotkeyManager {
    var onToggle: (() -> Void)?
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private let preferences: AppPreferences

    init(preferences: AppPreferences) {
        self.preferences = preferences
    }

    func registerDefault() {
        unregister()
        let keyCode = preferences.globalHotkeyKeyCode
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            // Never swallow keys while typing in a field (prevents Siri/dictation weirdness).
            if self.isEditingText { return event }
            if self.matches(event, keyCode: keyCode) {
                self.onToggle?()
                return nil
            }
            return event
        }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return }
            if self.isEditingText { return }
            if self.matches(event, keyCode: keyCode) {
                Task { @MainActor in self.onToggle?() }
            }
        }
    }

    /// Default: ⌃⌥B (avoids Spotlight / Siri / Option+Space input conflicts).
    private func matches(_ event: NSEvent, keyCode: UInt16) -> Bool {
        guard preferences.isOn(.hotkey) else { return false }
        let significant: NSEvent.ModifierFlags = [.control, .option, .shift, .command]
        let flags = event.modifierFlags.intersection(significant)
        var required = NSEvent.ModifierFlags(rawValue: preferences.globalHotkeyModifiers).intersection(significant)
        if required.isEmpty {
            required = [.control, .option]
        }
        return event.keyCode == keyCode && flags == required
    }

    private var isEditingText: Bool {
        guard let responder = NSApp.keyWindow?.firstResponder else { return false }
        return responder is NSTextView || responder is NSTextField
            || responder.className.contains("TextInput")
            || (responder as? NSView)?.enclosingScrollView?.documentView is NSTextView
    }

    func unregister() {
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
    }
}
