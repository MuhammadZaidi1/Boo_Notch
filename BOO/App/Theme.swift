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
enum BOOIcon {
    static func image(size: CGFloat) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            let k = rect.width / 18
            NSGraphicsContext.current?.cgContext.scaleBy(x: k, y: k)
            let inset = NSRect(x: 1, y: 1, width: 16, height: 16)
            NSColor(calibratedRed: 0.55, green: 0.5, blue: 0.78, alpha: 1).setFill()
            NSBezierPath(roundedRect: inset, xRadius: 4, yRadius: 4).fill()
            NSColor.black.withAlphaComponent(0.75).setFill()
            let eyeY = inset.midY + 1
            NSBezierPath(ovalIn: NSRect(x: inset.minX + 4, y: eyeY, width: 2.5, height: 3.5)).fill()
            NSBezierPath(ovalIn: NSRect(x: inset.maxX - 6.5, y: eyeY, width: 2.5, height: 3.5)).fill()
            NSBezierPath(ovalIn: NSRect(x: inset.midX - 2, y: inset.minY + 3.5, width: 4, height: 2)).fill()
            return true
        }
        image.isTemplate = false
        return image
    }
}
