import SwiftUI

struct GeneralSettingsView: View {
    @EnvironmentObject var preferences: AppPreferences
    @EnvironmentObject var loginItem: LoginItemManager
    @EnvironmentObject var container: DependencyContainer

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("General")
                .font(.largeTitle.bold())
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Form {
                Toggle("Launch at login", isOn: Binding(
                    get: { loginItem.isEnabled },
                    set: { loginItem.setEnabled($0); preferences.launchAtLogin = $0 }
                ))
                .onAppear { loginItem.refresh() }
                if let err = loginItem.lastError {
                    Text(err).foregroundStyle(.red).font(.caption)
                }
                Toggle("Start collapsed", isOn: $preferences.startCollapsed)
                Toggle("Show companion when collapsed", isOn: $preferences.showCompanionCollapsed)
                Toggle("Open notch on hover", isOn: $preferences.openOnHover)
                if preferences.openOnHover {
                    Slider(value: $preferences.hoverDelayMs, in: 100...1000, step: 50) {
                        Text("Hover delay \(Int(preferences.hoverDelayMs)) ms")
                    }
                }
                Toggle("Follow active display", isOn: $preferences.followActiveDisplay)
                Toggle("Show Dock icon", isOn: $preferences.showDockIcon)
                Toggle("Show BOO in menu bar (upper-right)", isOn: Binding(
                    get: { preferences.showMenuBarIcon },
                    set: { container.setMenuBarIconVisible($0) }
                ))
                Text("Menu bar item sits with Wi‑Fi / Control Center icons. Left-click toggles the notch; right-click opens a menu.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle("Reduce motion", isOn: $preferences.reduceMotion)
                Toggle("Sound effects", isOn: $preferences.soundEffects)
                Toggle("Hide panel from screen capture (best-effort)", isOn: Binding(
                    get: { preferences.hideFromScreenCapture },
                    set: {
                        preferences.hideFromScreenCapture = $0
                        container.notchWindowController.applySharingPolicy()
                    }
                ))
                Text("Global shortcut: ⌃⌥B (Control + Option + B). Ignored while typing in a text field.")
                    .foregroundStyle(.secondary)
            }
            .formStyle(.grouped)
        }
    }
}
