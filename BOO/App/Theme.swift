import SwiftUI
import AppKit

enum BOOTheme {
    static let panelBackground = Color(red: 0.07, green: 0.06, blue: 0.09)
    static let panelBorder = Color.white.opacity(0.08)
    static let primaryText = Color(red: 0.96, green: 0.95, blue: 0.93)
    static let secondaryText = Color(red: 0.62, green: 0.60, blue: 0.66)
    static let accent = Color(red: 0.72, green: 0.68, blue: 0.92) // lavender
    static let success = Color(red: 0.55, green: 0.82, blue: 0.70)
    static let warning = Color(red: 0.92, green: 0.72, blue: 0.42)

    static let tasksCard = Color(red: 0.55, green: 0.72, blue: 0.58)
    static let focusCard = Color(red: 0.40, green: 0.34, blue: 0.62)
    static let notepadCard = Color(red: 0.86, green: 0.78, blue: 0.48)
    static let calendarCard = Color(red: 0.48, green: 0.62, blue: 0.82)

    /// Dark ink for text on the pastel cards (WCAG AA+ on every card color).
    static let ink = Color(red: 0.09, green: 0.10, blue: 0.11)
    static let inkSecondary = Color(red: 0.09, green: 0.10, blue: 0.11).opacity(0.68)
    static let inkTertiary = Color(red: 0.09, green: 0.10, blue: 0.11).opacity(0.52)
    static let nsInk = NSColor(red: 0.09, green: 0.10, blue: 0.11, alpha: 1)

    static let reminderCard = Color(red: 0.93, green: 0.91, blue: 0.88)

    static let cardCorner: CGFloat = 14
    static let panelCorner: CGFloat = 18
    static let collapsedHeight: CGFloat = 32
    static let expandedWidth: CGFloat = 960
    static let expandedHeight: CGFloat = 420

    static let mono = Font.system(.body, design: .monospaced)
    static let monoLarge = Font.system(size: 36, weight: .medium, design: .monospaced)
    static let pixelLabel = Font.system(size: 10, weight: .semibold, design: .monospaced)
}

/// The one BOO glyph, drawn at any size; used by both the menu bar item and the notch header.
/// The notch companion, drawn once as a static image for the menu bar (same `CompanionFace` as the notch).
@MainActor
enum BOOIcon {
    static func image(size: CGFloat, look: CompanionLook = .boo) -> NSImage {
        let r = ImageRenderer(content: CompanionFace(look: look, size: size * 0.86, blinks: false).frame(width: size, height: size))
        r.scale = 3
        guard let cg = r.cgImage else { return NSImage(size: NSSize(width: size, height: size)) }
        return NSImage(cgImage: cg, size: NSSize(width: size, height: size))
    }
}


/// The notch body: flat top flush with the screen, rounded bottom corners, no border, a fine grain, slightly translucent.
struct NotchBlobBackground: View {
    var bottomRadius: CGFloat = 16

    var body: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: bottomRadius,
                                           bottomTrailingRadius: bottomRadius, topTrailingRadius: 0, style: .continuous)
        shape
            .fill(BOOTheme.panelBackground.opacity(0.94))
            .overlay(Canvas { ctx, size in
                var seed: UInt64 = 0x9E3779B97F4A7C15
                func next() -> Double {
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    return Double(seed >> 33) / Double(1 << 31)
                }
                for _ in 0..<Int(size.width * size.height / 60) {
                    let r = CGRect(x: next() * size.width, y: next() * size.height, width: 1, height: 1)
                    ctx.fill(Path(r), with: .color(.white.opacity(next() * 0.07)))
                }
            }.clipShape(shape).allowsHitTesting(false))
    }
}
