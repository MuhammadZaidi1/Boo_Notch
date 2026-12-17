import SwiftUI

struct KeepAwakeSettingsView: View {
    @EnvironmentObject var keepAwake: KeepAwakeManager
    @EnvironmentObject var preferences: AppPreferences
    private let presets: [(String, Double)] = [("30 min", 0.5), ("1 h", 1), ("2 h", 2), ("4 h", 4), ("8 h", 8)]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Keep Awake").font(.largeTitle.bold())
            statusCard
            Form {
                Section("Duration") {
                    Picker("Preset", selection: Binding(
                        get: { presets.first { $0.1 == keepAwake.selectedHours }?.1 ?? -1 },
                        set: { if $0 > 0 { keepAwake.selectedHours = $0; if keepAwake.isActive { keepAwake.start() } } }
                    )) {
                        ForEach(presets, id: \.1) { Text($0.0).tag($0.1) }
                        Text("Custom").tag(-1.0)
                    }
                    .pickerStyle(.segmented)
                    Slider(value: $keepAwake.selectedHours, in: 0.25...12, step: 0.25) { Text("Custom") }
                    Text("Next session: \(durationText(keepAwake.selectedHours))").font(.caption).foregroundStyle(.secondary)
                }
                Section {
                    Toggle("Keep awake during focus sessions", isOn: $preferences.keepAwakeDuringFocus)
                    Toggle("Keep the screen on", isOn: $preferences.keepScreenOn)
                        .onChange(of: preferences.keepScreenOn) { _, _ in keepAwake.refreshAssertion() }
                } header: { Text("Behavior") } footer: {
                    Text("With the screen on, the display stays lit. Without it, only the Mac stays awake and the screen can still dim.")
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
            Label(KeepAwakeManager.lidClosedLimitation, systemImage: "info.circle")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var statusCard: some View {
        HStack(spacing: 12) {
            Image(systemName: keepAwake.isActive ? "cup.and.saucer.fill" : "cup.and.saucer").font(.system(size: 26))
                .foregroundStyle(keepAwake.isActive ? Color.accentColor : .secondary)
            VStack(alignment: .leading, spacing: 2) {
                if keepAwake.isActive, let end = keepAwake.endsAt {
                    TimelineView(.periodic(from: .now, by: 1)) { ctx in
                        Text(remaining(end, now: ctx.date)).font(.title2.monospacedDigit().weight(.semibold))
                    }
                } else {
                    Text("Off").font(.title2.weight(.semibold))
                }
                Text(keepAwake.statusText).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Button(keepAwake.isActive ? "Stop" : "Start") { keepAwake.isActive ? keepAwake.stop() : keepAwake.start() }
                .buttonStyle(.borderedProminent)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.accentColor.opacity(0.12)))
    }

    private func remaining(_ end: Date, now: Date) -> String {
        let s = max(0, Int(end.timeIntervalSince(now)))
        return String(format: "%d:%02d:%02d left", s / 3600, (s % 3600) / 60, s % 60)
    }

    private func durationText(_ h: Double) -> String {
        h < 1 ? "\(Int(h * 60)) min" : String(format: h.truncatingRemainder(dividingBy: 1) == 0 ? "%.0f h" : "%.2f h", h)
    }
}
