import SwiftUI

/// Keep Awake inside the notch: start/stop, duration and behavior, so nobody has to open Settings.
struct KeepAwakeCardView: View {
    @ObservedObject var keepAwake: KeepAwakeManager
    @ObservedObject var preferences: AppPreferences
    private let presets: [(String, Double)] = [("30m", 0.5), ("1h", 1), ("2h", 2), ("4h", 4), ("8h", 8)]

    var body: some View {
        HStack(spacing: 10) {
            statusCard.frame(width: 300)
            optionsCard
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                Image(systemName: keepAwake.isActive ? "cup.and.saucer.fill" : "cup.and.saucer").font(.system(size: 20))
                Text("Keep Awake").font(.system(size: 14, weight: .bold))
            }
            if keepAwake.isActive, let end = keepAwake.endsAt {
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    Text(remaining(end, now: ctx.date)).font(.system(size: 24, weight: .bold, design: .rounded).monospacedDigit())
                }
            } else {
                Text("Off").font(.system(size: 24, weight: .bold, design: .rounded))
            }
            Text(keepAwake.statusText).font(.system(size: 11)).foregroundStyle(BOOTheme.inkSecondary).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button { keepAwake.isActive ? keepAwake.stop() : keepAwake.start() } label: {
                Text(keepAwake.isActive ? "Stop" : "Start")
                    .font(.system(size: 13, weight: .bold)).frame(maxWidth: .infinity).padding(.vertical, 6)
                    .background(Capsule().fill(BOOTheme.ink)).foregroundStyle(Color.white)
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(BOOTheme.ink)
        .padding(12)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: BOOTheme.cardCorner, style: .continuous).fill(BOOTheme.tasksCard))
    }

    private var optionsCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Duration").font(.system(size: 14, weight: .bold))
            HStack(spacing: 6) {
                ForEach(presets, id: \.1) { label, hours in
                    let on = keepAwake.selectedHours == hours
                    Button {
                        keepAwake.selectedHours = hours
                        if keepAwake.isActive { keepAwake.start() }
                    } label: {
                        Text(label).font(.system(size: 12, weight: .bold)).padding(.horizontal, 12).padding(.vertical, 4)
                            .background(Capsule().fill(on ? BOOTheme.ink : Color.white.opacity(0.5)))
                            .foregroundStyle(on ? Color.white : BOOTheme.ink)
                    }
                    .buttonStyle(.plain)
                }
            }
            Slider(value: $keepAwake.selectedHours, in: 0.25...12, step: 0.25).tint(BOOTheme.ink)
            Text("Custom: \(durationText(keepAwake.selectedHours)) for the next session")
                .font(.system(size: 11)).foregroundStyle(BOOTheme.inkSecondary)
            Divider().overlay(BOOTheme.ink.opacity(0.18))
            Text("Behavior").font(.system(size: 14, weight: .bold))
            Toggle("Keep awake during focus sessions", isOn: $preferences.keepAwakeDuringFocus)
            Toggle("Keep the screen on", isOn: $preferences.keepScreenOn)
                .onChange(of: preferences.keepScreenOn) { _, _ in keepAwake.refreshAssertion() }
            Spacer(minLength: 0)
        }
        .font(.system(size: 12, weight: .semibold))
        .toggleStyle(.switch).controlSize(.small)
        .foregroundStyle(BOOTheme.ink)
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: BOOTheme.cardCorner, style: .continuous).fill(BOOTheme.notepadCard))
    }

    private func remaining(_ end: Date, now: Date) -> String {
        let s = max(0, Int(end.timeIntervalSince(now)))
        return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
    }

    private func durationText(_ h: Double) -> String {
        h < 1 ? "\(Int(h * 60)) min" : String(format: h.truncatingRemainder(dividingBy: 1) == 0 ? "%.0f h" : "%.2f h", h)
    }
}
