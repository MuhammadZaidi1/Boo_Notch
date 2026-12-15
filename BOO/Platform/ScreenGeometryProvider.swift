import AppKit
import Foundation

struct ScreenNotchGeometry: Equatable {
    let screen: NSScreen
    let hasNotch: Bool
    let notchWidth: CGFloat
    let notchHeight: CGFloat
    let topCenter: CGPoint
    let safeTopInset: CGFloat
}

@MainActor
final class ScreenGeometryProvider {
    func primaryGeometry(followActive: Bool) -> ScreenNotchGeometry {
        let screen: NSScreen
        if followActive, let underMouse = NSScreen.screens.first(where: { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) }) {
            screen = underMouse
        } else {
            screen = NSScreen.main ?? NSScreen.screens.first!
        }
        return geometry(for: screen)
    }

    func geometry(for screen: NSScreen) -> ScreenNotchGeometry {
        let frame = screen.frame
        let visible = screen.visibleFrame
        let safeTop = max(0, frame.maxY - visible.maxY)
        let hasNotch: Bool
        let notchHeight: CGFloat
        let notchWidth: CGFloat
        if #available(macOS 12.0, *) {
            let inset = screen.safeAreaInsets.top
            hasNotch = inset > 0 || safeTop > 25
            notchHeight = max(inset, hasNotch ? 32 : 0)
            // Hardware camera housing is typically ~154–180pt; keep our estimate centered.
            notchWidth = hasNotch ? 160 : 0
        } else {
            hasNotch = safeTop > 25
            notchHeight = hasNotch ? 32 : 0
            notchWidth = hasNotch ? 160 : 0
        }
        let topCenter = CGPoint(x: frame.midX, y: frame.maxY)
        return ScreenNotchGeometry(
            screen: screen,
            hasNotch: hasNotch,
            notchWidth: notchWidth,
            notchHeight: notchHeight,
            topCenter: topCenter,
            safeTopInset: max(safeTop, notchHeight)
        )
    }

    /// Centered top capsule hugging the hardware notch (or top-center on non-notch Macs).
    func collapsedFrame(followActive: Bool, contentWidth: CGFloat) -> NSRect {
        let geo = primaryGeometry(followActive: followActive)
        let width: CGFloat
        if geo.hasNotch {
            // Sit snugly over the camera housing — not a wide banner.
            width = max(contentWidth, geo.notchWidth + 48)
        } else {
            width = max(contentWidth, 220)
        }
        let height = BOOTheme.collapsedHeight
        let x = geo.screen.frame.midX - width / 2
        let y = geo.screen.frame.maxY - height - (geo.hasNotch ? 0 : 4)
        return NSRect(x: x, y: y, width: width, height: height)
    }

    func expandedFrame(followActive: Bool) -> NSRect {
        let geo = primaryGeometry(followActive: followActive)
        let maxW = geo.screen.visibleFrame.width - 24
        let width = min(BOOTheme.expandedWidth, maxW)
        let height = min(BOOTheme.expandedHeight, geo.screen.visibleFrame.height - 40)
        let x = geo.screen.frame.midX - width / 2
        let y = geo.screen.frame.maxY - height - max(geo.safeTopInset, 8)
        return NSRect(x: x, y: y, width: width, height: height)
    }
}
