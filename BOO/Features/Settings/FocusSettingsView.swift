import SwiftUI

struct FocusSettingsView: View {
    @EnvironmentObject var preferences: AppPreferences
    @EnvironmentObject var container: DependencyContainer

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Focus").font(.largeTitle.bold())
            Form {
              Section("Focus") {
                Stepper("Focus \(preferences.focusMinutes) min", value: $preferences.focusMinutes, in: 1...120)
                Stepper("Short break \(preferences.shortBreakMinutes) min", value: $preferences.shortBreakMinutes, in: 1...60)
                Stepper("Long break \(preferences.longBreakMinutes) min", value: $preferences.longBreakMinutes, in: 1...90)
                Stepper("Long break after \(preferences.longBreakAfter) sessions", value: $preferences.longBreakAfter, in: 2...10)
                Toggle("Auto-start break", isOn: $preferences.autoStartBreak)
                Toggle("Auto-start next focus", isOn: $preferences.autoStartNextFocus)
                Toggle("Pause on lock / sleep", isOn: $preferences.pauseOnLockSleep)
              }
              Section {
                Toggle("Turn on Do Not Disturb during focus", isOn: $preferences.focusDNDSync)
                    .onChange(of: preferences.focusDNDSync) { _, on in
                        if on {
                            Task { await container.focusSystemSync.setUpIfNeeded() }
                        }
                    }
                if preferences.focusDNDSync {
                    Button("Share across devices: open Focus settings on this Mac") {
                        container.focusSystemSync.openFocusSettings()
                    }
                    Text("Turn on “Share across devices” for Do Not Disturb on this Mac (button above). Then turn on Share Across Devices on your iPhone too: Settings → Focus → Do Not Disturb. Without it, the iPhone will not follow.")
                        .font(.caption).foregroundStyle(.black)
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.yellow.opacity(0.85), in: RoundedRectangle(cornerRadius: 8))
                    Text(container.focusSystemSync.setupText)
                        .font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Button("Set up shortcuts") { Task { await container.focusSystemSync.installShortcuts() } }
                        Button("Check setup") { container.focusSystemSync.refreshSetup() }
                    }
                }
              } header: {
                Text("System Do Not Disturb")
              } footer: {
                Text("BOO adds two shortcuts, “BOO DND On” and “BOO DND Off”, and runs them when a focus session starts and ends. macOS asks you to click Add once for each. Your iPhone follows if Do Not Disturb is shared across devices (on by default). If Do Not Disturb was already on when a session started, BOO leaves it on.")
              }
              Section("Meetings") {
                Picker("Show join reminder before a meeting", selection: $preferences.meetingLeadMinutes) {
                    ForEach([1, 2, 3, 5, 10, 15, 30, 60], id: \.self) { m in Text("\(m) min").tag(m) }
                }
              }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
        }
    }
}
