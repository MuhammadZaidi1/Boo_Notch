import SwiftUI

struct KeepAwakeSettingsView: View {
    @EnvironmentObject var keepAwake: KeepAwakeManager
    @EnvironmentObject var preferences: AppPreferences

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Keep Awake").font(.largeTitle.bold())
            HStack {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 28))
                VStack(alignment: .leading) {
                    Text(keepAwake.isActive
                          ? keepAwake.endsAt.map { "Until \($0.formatted(date: .omitted, time: .shortened))" } ?? "Active"
                          : "4:00:00 style sessions")
                        .font(.title2.monospacedDigit())
                    Text(keepAwake.statusText)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if keepAwake.isActive {
                    Button("Stop") { keepAwake.stop() }
                        .buttonStyle(.borderedProminent)
                } else {
                    Button("Start") { keepAwake.start() }
                        .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.purple.opacity(0.15)))

            Slider(value: $keepAwake.selectedHours, in: 0.25...12, step: 0.25) {
                Text("Duration \(String(format: "%.2f", keepAwake.selectedHours)) hours")
            }

            Form {
                Toggle("During focus sessions", isOn: $preferences.keepAwakeDuringFocus)
                Toggle("Keep the screen on", isOn: $preferences.keepScreenOn)
                Toggle("Attempt lid-closed awake", isOn: $preferences.attemptLidClosedAwake)
            }
            .formStyle(.grouped)

            Label(KeepAwakeManager.lidClosedLimitation, systemImage: "shield")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
