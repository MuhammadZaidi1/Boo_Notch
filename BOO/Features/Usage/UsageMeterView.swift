import SwiftUI

struct UsageMeterStrip: View {
    @EnvironmentObject var usage: UsageAggregator
    @EnvironmentObject var preferences: AppPreferences

    private var enabled: [UsageSnapshot] {
        preferences.isOn(.usageMeters) ? usage.visibleSnapshots() : []
    }

    var body: some View {
        Group {
            if enabled.isEmpty {
                EmptyView()
            } else {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(enabled, id: \.provider) { snap in
                        meter(snap)
                    }
                    Spacer()
                }
                .padding(.horizontal, 4)
            }
        }
        // Re-evaluate when preference toggles change
        .onChange(of: preferences.showCodexMeter) { _, _ in }
        .onChange(of: preferences.showClaudeMeter) { _, _ in }
        .onChange(of: preferences.showCursorMeter) { _, _ in }
    }

    /// Session = mint, weekly = amber. No legend: the percentages in the header read in the same order as the bars.
    private static let barColors = [Color(red: 0.36, green: 0.80, blue: 0.62), Color(red: 0.97, green: 0.71, blue: 0.28)]

    private func meter(_ snap: UsageSnapshot) -> some View {
        let claude = snap.provider == .claude
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(snap.provider.displayName)
                    .font(BOOTheme.pixelLabel)
                Spacer()
                Text(headerLabel(snap, claude: claude))
                    .font(.system(size: 9, design: .monospaced))
            }
            .foregroundStyle(BOOTheme.secondaryText)
            if claude {
                // Two independent bars, one per limit window; a window the account didn't report stays an empty track.
                ForEach(0..<2, id: \.self) { i in
                    bar(percent: window(snap, minutes: i == 0 ? 300 : 10_080)?.usedPercent, color: Self.barColors[i])
                }
            } else {
                bar(percent: snap.windows.first?.usedPercent, color: BOOTheme.accent)
            }
        }
        .frame(width: 140)
    }

    private func window(_ snap: UsageSnapshot, minutes: Int) -> UsageWindow? {
        snap.windows.first { $0.periodMinutes == minutes }
    }

    private func bar(percent: Double?, color: Color) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                if let p = percent {
                    Capsule().fill(color).frame(width: geo.size.width * min(1, max(0, p / 100)))
                }
            }
        }
        .frame(height: 6)
    }

    private func headerLabel(_ snap: UsageSnapshot, claude: Bool) -> String {
        if snap.freshness == .unavailable { return "Unavailable" }
        if snap.freshness == .setupRequired { return "Not connected" }
        if claude {
            let parts = [300, 10_080].map { m in window(snap, minutes: m)?.usedPercent.map { String(format: "%.0f%%", $0) } ?? "—" }
            return parts.joined(separator: " · ")
        }
        return percentLabel(snap) ?? "—"
    }

    private func percentLabel(_ snap: UsageSnapshot) -> String? {
        guard let p = snap.windows.first?.usedPercent else { return nil }
        return String(format: "%.0f%%", p)
    }
}

/// One provider's meters, built only from normalised data: a bar per limit window, its reset time, and the
/// last successful update. Missing data shows as unavailable, never as 0%.
struct UsageSectionView: View {
    let snap: UsageSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(snap.provider.displayName).font(.system(size: 12, weight: .semibold))
                if let plan = snap.planLabel { Text(plan).font(.caption2).foregroundStyle(.secondary) }
                Spacer()
                if snap.freshness == .stale { Text("STALE").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(.orange) }
            }
            if snap.windows.isEmpty {
                // Why it's empty is logged (usageLog), never shown: the user only needs to know it isn't available.
                Text(snap.freshness == .setupRequired ? "Not connected" : "Usage unavailable").font(.caption).foregroundStyle(.secondary)
            } else {
                ForEach(Array(snap.windows.enumerated()), id: \.offset) { _, w in row(w) }
                Text("Updated " + snap.refreshedAt.formatted(date: .omitted, time: .shortened)).font(.caption2).foregroundStyle(.tertiary)
            }
        }
    }

    private func row(_ w: UsageWindow) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(w.name).font(.system(size: 11))
                Spacer()
                Text(w.usedPercent.map { String(format: "%.0f%%", $0) } ?? "—").font(.system(size: 11, weight: .medium, design: .monospaced))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.25))
                    if let p = w.usedPercent {
                        Capsule().fill(p >= 90 ? Color.red : p >= 70 ? Color.orange : Color.accentColor)
                            .frame(width: geo.size.width * min(1, max(0, p / 100)))
                    }
                }
            }
            .frame(height: 5)
            if let reset = w.resetLabel() { Text(reset).font(.system(size: 10)).foregroundStyle(.secondary) }
        }
    }
}
