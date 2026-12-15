import Foundation
import Combine
import AppKit

@MainActor
final class AppPreferences: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var launchAtLogin: Bool {
        didSet { defaults.set(launchAtLogin, forKey: Keys.launchAtLogin) }
    }
    @Published var startCollapsed: Bool {
        didSet { defaults.set(startCollapsed, forKey: Keys.startCollapsed) }
    }
    @Published var showCompanionCollapsed: Bool {
        didSet { defaults.set(showCompanionCollapsed, forKey: Keys.showCompanionCollapsed) }
    }
    @Published var openOnHover: Bool {
        didSet { defaults.set(openOnHover, forKey: Keys.openOnHover) }
    }
    @Published var hoverDelayMs: Double {
        didSet { defaults.set(hoverDelayMs, forKey: Keys.hoverDelayMs) }
    }
    @Published var followActiveDisplay: Bool {
        didSet { defaults.set(followActiveDisplay, forKey: Keys.followActiveDisplay) }
    }
    @Published var showDockIcon: Bool {
        didSet {
            defaults.set(showDockIcon, forKey: Keys.showDockIcon)
            NSApp.setActivationPolicy(showDockIcon ? .regular : .accessory)
        }
    }
    @Published var showMenuBarIcon: Bool {
        didSet { defaults.set(showMenuBarIcon, forKey: Keys.showMenuBarIcon) }
    }
    @Published var reduceMotion: Bool {
        didSet { defaults.set(reduceMotion, forKey: Keys.reduceMotion) }
    }
    @Published var soundEffects: Bool {
        didSet { defaults.set(soundEffects, forKey: Keys.soundEffects) }
    }
    @Published var hideFromScreenCapture: Bool {
        didSet { defaults.set(hideFromScreenCapture, forKey: Keys.hideFromScreenCapture) }
    }
    @Published var focusMinutes: Int {
        didSet { defaults.set(focusMinutes, forKey: Keys.focusMinutes) }
    }
    @Published var shortBreakMinutes: Int {
        didSet { defaults.set(shortBreakMinutes, forKey: Keys.shortBreakMinutes) }
    }
    @Published var longBreakMinutes: Int {
        didSet { defaults.set(longBreakMinutes, forKey: Keys.longBreakMinutes) }
    }
    @Published var longBreakAfter: Int {
        didSet { defaults.set(longBreakAfter, forKey: Keys.longBreakAfter) }
    }
    @Published var autoStartBreak: Bool {
        didSet { defaults.set(autoStartBreak, forKey: Keys.autoStartBreak) }
    }
    @Published var autoStartNextFocus: Bool {
        didSet { defaults.set(autoStartNextFocus, forKey: Keys.autoStartNextFocus) }
    }
    @Published var pauseOnLockSleep: Bool {
        didSet { defaults.set(pauseOnLockSleep, forKey: Keys.pauseOnLockSleep) }
    }
    @Published var tasksBeforeMore: Int {
        didSet { defaults.set(tasksBeforeMore, forKey: Keys.tasksBeforeMore) }
    }
    @Published var meetingLeadMinutes: Int {
        didSet { defaults.set(meetingLeadMinutes, forKey: Keys.meetingLeadMinutes) }
    }
    @Published var showEventTitles: Bool {
        didSet { defaults.set(showEventTitles, forKey: Keys.showEventTitles) }
    }
    @Published var holidayOutfits: Bool {
        didSet { defaults.set(holidayOutfits, forKey: Keys.holidayOutfits) }
    }
    @Published var hungerCooldownMinutes: Int {
        didSet { defaults.set(hungerCooldownMinutes, forKey: Keys.hungerCooldownMinutes) }
    }
    @Published var anonymousAnalytics: Bool {
        didSet { defaults.set(anonymousAnalytics, forKey: Keys.anonymousAnalytics) }
    }
    @Published var keepAwakeDuringFocus: Bool {
        didSet { defaults.set(keepAwakeDuringFocus, forKey: Keys.keepAwakeDuringFocus) }
    }
    @Published var keepScreenOn: Bool {
        didSet { defaults.set(keepScreenOn, forKey: Keys.keepScreenOn) }
    }
    @Published var attemptLidClosedAwake: Bool {
        didSet { defaults.set(attemptLidClosedAwake, forKey: Keys.attemptLidClosedAwake) }
    }
    @Published var primaryUsageProvider: String {
        didSet { defaults.set(primaryUsageProvider, forKey: Keys.primaryUsageProvider) }
    }
    @Published var showCodexMeter: Bool {
        didSet { defaults.set(showCodexMeter, forKey: Keys.showCodexMeter) }
    }
    @Published var showClaudeMeter: Bool {
        didSet { defaults.set(showClaudeMeter, forKey: Keys.showClaudeMeter) }
    }
    @Published var showCursorMeter: Bool {
        didSet { defaults.set(showCursorMeter, forKey: Keys.showCursorMeter) }
    }
    @Published var enabledReminderListIDs: [String] {
        didSet { defaults.set(enabledReminderListIDs, forKey: Keys.enabledReminderListIDs) }
    }
    @Published var enabledCalendarIDs: [String] {
        didSet { defaults.set(enabledCalendarIDs, forKey: Keys.enabledCalendarIDs) }
    }
    @Published var globalHotkeyKeyCode: UInt16 {
        didSet { defaults.set(Int(globalHotkeyKeyCode), forKey: Keys.globalHotkeyKeyCode) }
    }
    @Published var globalHotkeyModifiers: UInt {
        didSet { defaults.set(Int(globalHotkeyModifiers), forKey: Keys.globalHotkeyModifiers) }
    }

    private enum Keys {
        static let launchAtLogin = "boo.launchAtLogin"
        static let startCollapsed = "boo.startCollapsed"
        static let showCompanionCollapsed = "boo.showCompanionCollapsed"
        static let openOnHover = "boo.openOnHover"
        static let hoverDelayMs = "boo.hoverDelayMs"
        static let followActiveDisplay = "boo.followActiveDisplay"
        static let showDockIcon = "boo.showDockIcon"
        static let showMenuBarIcon = "boo.showMenuBarIcon"
        static let reduceMotion = "boo.reduceMotion"
        static let soundEffects = "boo.soundEffects"
        static let hideFromScreenCapture = "boo.hideFromScreenCapture"
        static let focusMinutes = "boo.focusMinutes"
        static let shortBreakMinutes = "boo.shortBreakMinutes"
        static let longBreakMinutes = "boo.longBreakMinutes"
        static let longBreakAfter = "boo.longBreakAfter"
        static let autoStartBreak = "boo.autoStartBreak"
        static let autoStartNextFocus = "boo.autoStartNextFocus"
        static let pauseOnLockSleep = "boo.pauseOnLockSleep"
        static let tasksBeforeMore = "boo.tasksBeforeMore"
        static let meetingLeadMinutes = "boo.meetingLeadMinutes"
        static let showEventTitles = "boo.showEventTitles"
        static let holidayOutfits = "boo.holidayOutfits"
        static let hungerCooldownMinutes = "boo.hungerCooldownMinutes"
        static let anonymousAnalytics = "boo.anonymousAnalytics"
        static let keepAwakeDuringFocus = "boo.keepAwakeDuringFocus"
        static let keepScreenOn = "boo.keepScreenOn"
        static let attemptLidClosedAwake = "boo.attemptLidClosedAwake"
        static let primaryUsageProvider = "boo.primaryUsageProvider"
        static let showCodexMeter = "boo.showCodexMeter"
        static let showClaudeMeter = "boo.showClaudeMeter"
        static let showCursorMeter = "boo.showCursorMeter"
        static let enabledReminderListIDs = "boo.enabledReminderListIDs"
        static let enabledCalendarIDs = "boo.enabledCalendarIDs"
        static let globalHotkeyKeyCode = "boo.globalHotkeyKeyCode"
        static let globalHotkeyModifiers = "boo.globalHotkeyModifiers"
    }

    init() {
        let d = UserDefaults.standard
        launchAtLogin = d.object(forKey: Keys.launchAtLogin) as? Bool ?? false
        startCollapsed = d.object(forKey: Keys.startCollapsed) as? Bool ?? true
        showCompanionCollapsed = d.object(forKey: Keys.showCompanionCollapsed) as? Bool ?? true
        openOnHover = d.object(forKey: Keys.openOnHover) as? Bool ?? true
        hoverDelayMs = d.object(forKey: Keys.hoverDelayMs) as? Double ?? 350
        followActiveDisplay = d.object(forKey: Keys.followActiveDisplay) as? Bool ?? false
        showDockIcon = d.object(forKey: Keys.showDockIcon) as? Bool ?? true
        showMenuBarIcon = d.object(forKey: Keys.showMenuBarIcon) as? Bool ?? true
        reduceMotion = d.object(forKey: Keys.reduceMotion) as? Bool ?? false
        soundEffects = d.object(forKey: Keys.soundEffects) as? Bool ?? true
        hideFromScreenCapture = d.object(forKey: Keys.hideFromScreenCapture) as? Bool ?? true
        focusMinutes = d.object(forKey: Keys.focusMinutes) as? Int ?? 25
        shortBreakMinutes = d.object(forKey: Keys.shortBreakMinutes) as? Int ?? 5
        longBreakMinutes = d.object(forKey: Keys.longBreakMinutes) as? Int ?? 15
        longBreakAfter = d.object(forKey: Keys.longBreakAfter) as? Int ?? 4
        autoStartBreak = d.object(forKey: Keys.autoStartBreak) as? Bool ?? false
        autoStartNextFocus = d.object(forKey: Keys.autoStartNextFocus) as? Bool ?? false
        pauseOnLockSleep = d.object(forKey: Keys.pauseOnLockSleep) as? Bool ?? true
        tasksBeforeMore = d.object(forKey: Keys.tasksBeforeMore) as? Int ?? 8
        meetingLeadMinutes = d.object(forKey: Keys.meetingLeadMinutes) as? Int ?? 5
        showEventTitles = d.object(forKey: Keys.showEventTitles) as? Bool ?? true
        holidayOutfits = d.object(forKey: Keys.holidayOutfits) as? Bool ?? false
        hungerCooldownMinutes = d.object(forKey: Keys.hungerCooldownMinutes) as? Int ?? 30
        anonymousAnalytics = d.object(forKey: Keys.anonymousAnalytics) as? Bool ?? false
        keepAwakeDuringFocus = d.object(forKey: Keys.keepAwakeDuringFocus) as? Bool ?? false
        keepScreenOn = d.object(forKey: Keys.keepScreenOn) as? Bool ?? true
        attemptLidClosedAwake = d.object(forKey: Keys.attemptLidClosedAwake) as? Bool ?? false
        primaryUsageProvider = d.string(forKey: Keys.primaryUsageProvider) ?? "codex"
        // Meters off until user enables them in Settings → Provider Accounts
        showCodexMeter = d.object(forKey: Keys.showCodexMeter) as? Bool ?? false
        showClaudeMeter = d.object(forKey: Keys.showClaudeMeter) as? Bool ?? false
        showCursorMeter = d.object(forKey: Keys.showCursorMeter) as? Bool ?? false
        enabledReminderListIDs = d.stringArray(forKey: Keys.enabledReminderListIDs) ?? []
        enabledCalendarIDs = d.stringArray(forKey: Keys.enabledCalendarIDs) ?? []
        // Default ⌃⌥B (keyCode 11 = B). Avoids Option+Space / Spotlight / Siri conflicts.
        globalHotkeyKeyCode = UInt16(d.object(forKey: Keys.globalHotkeyKeyCode) as? Int ?? 11)
        let defaultMods = Int(NSEvent.ModifierFlags.control.union(.option).rawValue)
        globalHotkeyModifiers = UInt(d.object(forKey: Keys.globalHotkeyModifiers) as? Int ?? defaultMods)
    }
}
