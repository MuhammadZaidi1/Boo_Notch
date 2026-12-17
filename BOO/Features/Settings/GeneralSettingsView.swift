import SwiftUI

struct GeneralSettingsView: View {
    @EnvironmentObject var preferences: AppPreferences
    @EnvironmentObject var loginItem: LoginItemManager
    @EnvironmentObject var container: DependencyContainer
    @AppStorage(PillTheme.storageKey) private var pillTheme = PillTheme.midnight.rawValue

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
                Toggle("Show companion when collapsed", isOn: $preferences.showCompanionCollapsed)
                Text("Shows your buddy in the closed notch. Hover it (or the notch) to open, when “Open notch on hover” is on.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Toggle("Show music player in the notch", isOn: $preferences.musicEnabled)
                Text("Shows what’s playing in Spotify or Music: waves in the closed notch, and a player with lyrics when open. Lyrics come from lrclib.net, which only receives the song and artist.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Toggle("Open notch on hover", isOn: $preferences.openOnHover)
                if preferences.openOnHover {
                    Slider(value: $preferences.hoverDelayMs, in: 0...600, step: 25) {
                        Text("Hover delay \(Int(preferences.hoverDelayMs)) ms")
                    }
                }
                Toggle("Follow active display", isOn: $preferences.followActiveDisplay)
                Toggle("Show Dock icon", isOn: $preferences.showDockIcon)
                Toggle("Show BOO in menu bar (upper-right)", isOn: Binding(
                    get: { preferences.showMenuBarIcon },
                    set: { container.setMenuBarIconVisible($0) }
                ))
                Text("Static BOO icon in the menu bar. Left- or right-click opens the same menu; it never opens the notch.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker("Pill color", selection: $pillTheme) {
                    ForEach(PillTheme.allCases) { t in
                        Label { Text(t.title) } icon: { Image(systemName: "circle.fill").foregroundStyle(t.color) }.tag(t.rawValue)
                    }
                }
                Text("Notch width").font(.subheadline.weight(.semibold))
                WidthRow(title: "Music pill · Macs with a notch", value: $preferences.notchPillExtra, range: 20...200,
                         defaultValue: AppPreferences.defaultNotchPillExtra, prefix: "notch +")
                WidthRow(title: "Closed notch · Macs with a notch", value: $preferences.notchPlainExtra, range: 0...160,
                         defaultValue: AppPreferences.defaultNotchPlainExtra, prefix: "notch +")
                WidthRow(title: "Music pill · Macs without a notch", value: $preferences.plainPillWidth, range: 120...420,
                         defaultValue: AppPreferences.defaultPlainPillWidth, prefix: "")
                WidthRow(title: "Closed notch · Macs without a notch", value: $preferences.plainNotchWidth, range: 120...420,
                         defaultValue: AppPreferences.defaultPlainNotchWidth, prefix: "")
                Text("On a notch Mac the closed notch can't be narrower than the hardware notch, so those two widths only grow.")
                    .font(.caption).foregroundStyle(.secondary)
                Toggle("Reduce motion", isOn: $preferences.reduceMotion)
                Toggle("Sound effects", isOn: $preferences.soundEffects)
                if preferences.soundEffects {
                    SoundPickerRow(title: "Task completed", selection: $preferences.taskDoneSound, volume: 0.3)
                    SoundPickerRow(title: "Timer finished", selection: $preferences.timerDoneSound)
                    SoundPickerRow(title: "Break finished", selection: $preferences.breakDoneSound)
                }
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
            .scrollDisabled(true)
        }
    }
}

private struct SoundPickerRow: View {
    let title: String
    @Binding var selection: String
    var volume: Float = 0.6

    var body: some View {
        HStack {
            Picker(title, selection: $selection) {
                ForEach(BOOSound.library, id: \.self) { Text($0).tag($0) }
            }
            .onChange(of: selection) { _, new in BOOSound.play(new, volume: volume) }
            Button { BOOSound.play(selection, volume: volume) } label: { Image(systemName: "play.fill") }
                .buttonStyle(.borderless)
                .help("Preview")
        }
    }
}


/// One width slider with its current value and a small reset-to-default button.
private struct WidthRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let defaultValue: Double
    let prefix: String

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 8) {
                Slider(value: $value, in: range, step: 2).frame(width: 150)
                Text("\(prefix)\(Int(value)) pt").font(.caption.monospacedDigit()).foregroundStyle(.secondary).frame(width: 74, alignment: .trailing)
                Button { value = defaultValue } label: { Image(systemName: "arrow.counterclockwise") }
                    .buttonStyle(.borderless).help("Reset to default").disabled(value == defaultValue)
            }
        }
    }
}
