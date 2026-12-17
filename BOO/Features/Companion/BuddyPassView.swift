import SwiftUI

/// The Buddy Card: an achievement-style card (also the exported image) with a subtle mouse-driven tilt.
struct BuddyPassView: View {
    @EnvironmentObject var companionStore: CompanionStore
    @EnvironmentObject var buddyPass: BuddyPassService
    /// Set only when floating over the notch; Settings shows the card without any close control.
    var onClose: (() -> Void)?
    @State private var saveMessage: String?
    @State private var tilt: CGSize = .zero

    private let cardSize = CGSize(width: 640, height: 400)

    var body: some View {
        let width: CGFloat = onClose == nil ? 460 : 400
        let scale = width / cardSize.width
        VStack(spacing: 12) {
            AchievementCardView(
                snap: buddyPass.snapshot(),
                look: CompanionLook(rawValue: companionStore.profile?.appearanceID ?? "") ?? .boo,
                outfit: companionStore.profile?.outfit ?? .none,
                animated: true
            )
            .scaleEffect(scale)
            .frame(width: width, height: cardSize.height * scale)
            .overlay(
                LinearGradient(colors: [.white.opacity(0.14), .clear], startPoint: UnitPoint(x: 0.5 + tilt.width * 0.5, y: 0.5 + tilt.height * 0.5), endPoint: .bottomTrailing)
                    .blendMode(.plusLighter).allowsHitTesting(false).clipShape(RoundedRectangle(cornerRadius: 16 * scale * 1.5))
            )
            .modifier(Tilt(tilt: tilt))
            .overlay(Color.clear.contentShape(Rectangle()).onContinuousHover(coordinateSpace: .local) { phase in
                switch phase {
                case .active(let p):
                    tilt = CGSize(width: max(-1, min(1, (p.x / width - 0.5) * 2)), height: max(-1, min(1, (p.y / (cardSize.height * scale) - 0.5) * 2)))
                case .ended:
                    tilt = .zero
                }
            })
            .animation(.interpolatingSpring(stiffness: 140, damping: 16), value: tilt)

            HStack {
                Button("Save Image") {
                    buddyPass.saveImage { saveMessage = $0 }
                }
                if let saveMessage {
                    Text(saveMessage).font(.caption).foregroundStyle(onClose == nil ? Color.secondary : BOOTheme.secondaryText)
                }
                Spacer()
                if let onClose {
                    Button("Close") { onClose() }.keyboardShortcut(.cancelAction)
                }
            }
            .buttonStyle(.bordered)
            .frame(width: width)
        }
        .padding(onClose == nil ? 0 : 16)
        .background(
            Group {
                if onClose != nil {
                    RoundedRectangle(cornerRadius: 18).fill(BOOTheme.panelBackground)
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(BOOTheme.panelBorder))
                }
            }
        )
    }
}

private struct Tilt: ViewModifier {
    let tilt: CGSize
    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(Double(-tilt.height) * 6), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            .rotation3DEffect(.degrees(Double(tilt.width) * 8), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .offset(x: tilt.width * 3, y: tilt.height * 2)
    }
}

/// Fixed 640×400 composition, used for both the on-screen card and the exported PNG.
struct AchievementCardView: View {
    let snap: BuddyPassService.Snapshot
    let look: CompanionLook
    let outfit: HolidayOutfit
    /// Blink on screen; the exported PNG stays eyes-open.
    var animated = false

    private var achievement: (title: String, detail: String) {
        if snap.focusedSeconds >= 36_000 { return ("Deep Focus Master", "10+ hours of focus together") }
        if snap.tasksFed >= 25 { return ("Task Devourer", "\(snap.tasksFed) tasks fed") }
        if snap.meetingsSurvived >= 5 { return ("Meeting Survivor", "\(snap.meetingsSurvived) meetings survived") }
        if snap.tasksFed >= 1 { return ("First Bite", "Fed \(snap.tasksFed) task\(snap.tasksFed == 1 ? "" : "s") so far") }
        return ("Freshly Hatched", "Feed me your first task")
    }

    var body: some View {
        let accent = look.color
        ZStack {
            LinearGradient(colors: [Color(red: 0.13, green: 0.10, blue: 0.20), Color(red: 0.05, green: 0.05, blue: 0.09)], startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [accent.opacity(0.45), .clear], center: UnitPoint(x: 0.25, y: 0.42), startRadius: 10, endRadius: 260)
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("BOO · BUDDY PASS").font(.system(size: 13, weight: .semibold, design: .monospaced)).foregroundStyle(.white.opacity(0.6))
                    Spacer()
                    Text(snap.buddyNumber).font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundStyle(accent.mix(with: .white, 0.3))
                }
                Spacer(minLength: 0)
                HStack(spacing: 32) {
                    CompanionFace(look: look, size: 150, outfit: outfit, blinks: animated).frame(width: 190, height: 190).padding(.top, 14)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("ACHIEVEMENT UNLOCKED").font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundStyle(accent.mix(with: .white, 0.35))
                        Text(achievement.title).font(.system(size: 34, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                            .lineLimit(2).minimumScaleFactor(0.7)
                        Text(achievement.detail).font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.7))
                        HStack(spacing: 8) {
                            Text(snap.name).font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                            Text(snap.status).font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(Color.black.opacity(0.8))
                                .padding(.horizontal, 9).padding(.vertical, 4).background(Capsule().fill(accent.mix(with: .white, 0.25)))
                        }.padding(.top, 4)
                    }
                    Spacer(minLength: 0)
                }
                Spacer(minLength: 0)
                HStack(spacing: 10) {
                    metric("Together", "\(snap.daysTogether)d")
                    metric("Tasks Fed", "\(snap.tasksFed)")
                    metric("Focused", format(snap.focusedSeconds))
                    metric("Meetings", "\(snap.meetingsSurvived)")
                }
            }
            .padding(30)
        }
        .frame(width: 640, height: 400)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 1.5))
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased()).font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(.white.opacity(0.5))
            Text(value).font(.system(size: 20, weight: .bold, design: .rounded)).foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.07)))
    }

    private func format(_ seconds: Int) -> String {
        let h = seconds / 3600, m = (seconds % 3600) / 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }
}
