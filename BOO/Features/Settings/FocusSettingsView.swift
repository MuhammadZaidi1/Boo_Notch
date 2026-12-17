import SwiftUI

struct FocusSettingsView: View {
    @EnvironmentObject var preferences: AppPreferences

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
