import SwiftUI

struct UsageMeterStrip: View {
    @EnvironmentObject var usage: UsageAggregator
    @EnvironmentObject var preferences: AppPreferences

    private var enabled: [UsageSnapshot] {
        usage.visibleSnapshots()
    }

    var body: some View {
        Group {
            if enabled.isEmpty {
                EmptyView()
            } else {
                HStack(spacing: 12) {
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

    private func meter(_ snap: UsageSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(snap.provider.displayName)
                    .font(BOOTheme.pixelLabel)
                Spacer()
                Text(snap.freshness == .unavailable ? "Unavailable" : snap.freshness == .setupRequired ? "Setup" : (percentLabel(snap) ?? "—"))
                    .font(.system(size: 9, design: .monospaced))
            }
            .foregroundStyle(BOOTheme.secondaryText)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    if let p = snap.windows.first?.usedPercent {
                        Capsule()
                            .fill(BOOTheme.accent)
                            .frame(width: geo.size.width * min(1, max(0, p / 100)))
                    }
                }
            }
            .frame(height: 6)
        }
        .frame(width: 140)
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
                Text(snap.statusMessage ?? "Unavailable").font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(Array(snap.windows.enumerated()), id: \.offset) { _, w in row(w) }
                if snap.provider == .claude {
                    Text("Weekly cap: not exposed (Claude reports a percentage only)").font(.caption2).foregroundStyle(.secondary)
                }
                if let m = snap.statusMessage { Text(m).font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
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
            Text(w.resetLabel() ?? (w.usedPercent == nil ? "reset since last use" : "reset time not reported"))
                .font(.system(size: 10)).foregroundStyle(.secondary)
        }
    }
}
