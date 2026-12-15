import SwiftUI

struct TasksSettingsView: View {
    @EnvironmentObject var preferences: AppPreferences

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Tasks").font(.largeTitle.bold())
            Form {
                Stepper("Tasks before +MORE: \(preferences.tasksBeforeMore)", value: $preferences.tasksBeforeMore, in: 2...10)
                Text("Title click edits; only ▶ starts focus. One active task at a time.")
                    .foregroundStyle(.secondary)
            }
            .formStyle(.grouped)
        }
    }
}
