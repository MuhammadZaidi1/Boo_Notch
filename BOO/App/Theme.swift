import SwiftUI

enum BOOTheme {
    static let panelBackground = Color(red: 0.07, green: 0.06, blue: 0.09)
    static let panelBorder = Color.white.opacity(0.08)
    static let primaryText = Color(red: 0.96, green: 0.95, blue: 0.93)
    static let secondaryText = Color(red: 0.62, green: 0.60, blue: 0.66)
    static let accent = Color(red: 0.72, green: 0.68, blue: 0.92) // lavender
    static let success = Color(red: 0.55, green: 0.82, blue: 0.70)
    static let warning = Color(red: 0.92, green: 0.72, blue: 0.42)

    static let tasksCard = Color(red: 0.55, green: 0.72, blue: 0.58)
    static let focusCard = Color(red: 0.62, green: 0.55, blue: 0.78)
    static let notepadCard = Color(red: 0.86, green: 0.78, blue: 0.48)
    static let calendarCard = Color(red: 0.48, green: 0.62, blue: 0.82)

    static let cardCorner: CGFloat = 14
    static let panelCorner: CGFloat = 18
    static let collapsedHeight: CGFloat = 34
    static let expandedWidth: CGFloat = 960
    static let expandedHeight: CGFloat = 420

    static let mono = Font.system(.body, design: .monospaced)
    static let monoLarge = Font.system(size: 36, weight: .medium, design: .monospaced)
    static let pixelLabel = Font.system(size: 10, weight: .semibold, design: .monospaced)
}
