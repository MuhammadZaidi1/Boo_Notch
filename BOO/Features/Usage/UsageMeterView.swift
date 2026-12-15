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
                Text(snap.freshness == .unavailable ? "Unavailable" : (percentLabel(snap) ?? snap.sourceKind.rawValue))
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
