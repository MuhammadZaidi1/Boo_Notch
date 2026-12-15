import SwiftUI

struct CompanionView: View {
    @EnvironmentObject var companionStore: CompanionStore
    var size: CGFloat = 32

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.2)
                .fill(pixelFill)
                .frame(width: size, height: size)
            // Simple pixel face
            VStack(spacing: size * 0.08) {
                HStack(spacing: size * 0.22) {
                    Capsule().fill(Color.black.opacity(0.75)).frame(width: size * 0.12, height: eyeHeight)
                    Capsule().fill(Color.black.opacity(0.75)).frame(width: size * 0.12, height: eyeHeight)
                }
                Capsule()
                    .fill(mouthColor)
                    .frame(width: size * 0.28, height: size * 0.08)
            }
            if companionStore.profile?.mood == .meeting {
                Image(systemName: "headset")
                    .font(.system(size: size * 0.35))
                    .foregroundStyle(.white)
                    .offset(x: size * 0.28, y: -size * 0.28)
            }
            outfitBadge
        }
        .help(moodHelp)
    }

    private var eyeHeight: CGFloat {
        let blink = companionStore.animationFrame == 2
        return blink ? size * 0.04 : size * 0.14
    }

    private var pixelFill: Color {
        switch companionStore.profile?.mood {
        case .focusing: return BOOTheme.accent
        case .fed: return BOOTheme.success
        case .hungry: return BOOTheme.warning.opacity(0.85)
        case .meeting: return Color(red: 0.35, green: 0.4, blue: 0.7)
        case .resting, .timedBreak: return Color(red: 0.35, green: 0.32, blue: 0.42)
        default: return Color(red: 0.55, green: 0.5, blue: 0.78)
        }
    }

    private var mouthColor: Color {
        companionStore.profile?.mood == .hungry ? BOOTheme.warning : Color.black.opacity(0.55)
    }

    @ViewBuilder
    private var outfitBadge: some View {
        if let outfit = companionStore.profile?.outfit, outfit != .none {
            Text(outfitEmoji(outfit))
                .font(.system(size: size * 0.35))
                .offset(y: -size * 0.45)
        }
    }

    private func outfitEmoji(_ o: HolidayOutfit) -> String {
        switch o {
        case .halloween: return "🎃"
        case .winter: return "❄️"
        case .newYear: return "✨"
        case .eid: return "🌙"
        case .none: return ""
        }
    }

    private var moodHelp: String {
        companionStore.profile?.mood.rawValue.uppercased() ?? "IDLE"
    }
}
