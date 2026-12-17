import AppKit
import Foundation

struct ScreenNotchGeometry: Equatable {
    let screen: NSScreen
    let hasNotch: Bool
    /// Hardware notch, or a synthetic top-center rect on non-notch Macs (e.g. M1 Air).
    let notchRect: NSRect
    let notchWidth: CGFloat
    let notchHeight: CGFloat
    let topCenter: CGPoint
    let safeTopInset: CGFloat
}

@MainActor
final class ScreenGeometryProvider {
    /// Classic menu-bar height used when inventing a notch on Air / non-notch displays.
    private let syntheticNotchHeight: CGFloat = 32
    private let syntheticNotchWidth: CGFloat = 240

    func primaryGeometry(followActive: Bool) -> ScreenNotchGeometry {
        geometry(for: preferredScreen(followActive: followActive))
    }

    private func preferredScreen(followActive: Bool) -> NSScreen {
        if followActive,
           let underMouse = NSScreen.screens.first(where: { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) }) {
            return underMouse
        }
        // Prefer built-in display (Air / Pro laptop lid).
        for screen in NSScreen.screens {
            if let num = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
               CGDisplayIsBuiltin(CGDirectDisplayID(num.uint32Value)) != 0 {
                return screen
            }
        }
        return NSScreen.main ?? NSScreen.screens.first!
    }

    /// Real camera-housing gap, if this display has one.
    func hardwareNotchRect(for screen: NSScreen) -> NSRect? {
        guard let left = screen.auxiliaryTopLeftArea,
              let right = screen.auxiliaryTopRightArea else { return nil }
        let height = max(screen.safeAreaInsets.top, 1)
        let width = right.minX - left.maxX
        guard width > 0, height > 0 else { return nil }
        return NSRect(
            x: left.maxX,
            y: screen.frame.maxY - height,
            width: width,
            height: height
        )
    }

    /// Always returns a rect: hardware notch, or a fake notch flush to the top-center menu bar.
    func notchRect(for screen: NSScreen) -> NSRect {
        if let hardware = hardwareNotchRect(for: screen) {
            return hardware
        }
        let menuBar = max(24, screen.frame.maxY - screen.visibleFrame.maxY)
        let height = max(syntheticNotchHeight, menuBar)
        let width = syntheticNotchWidth
        return NSRect(
            x: screen.frame.midX - width / 2,
            y: screen.frame.maxY - height,
            width: width,
            height: height
        )
    }

    func geometry(for screen: NSScreen) -> ScreenNotchGeometry {
        let hardware = hardwareNotchRect(for: screen)
        let notch = notchRect(for: screen)
        let frame = screen.frame
        let safeTop = max(0, frame.maxY - screen.visibleFrame.maxY)
        return ScreenNotchGeometry(
            screen: screen,
            hasNotch: hardware != nil,
            notchRect: notch,
            notchWidth: notch.width,
            notchHeight: notch.height,
            topCenter: CGPoint(x: notch.midX, y: frame.maxY),
            safeTopInset: max(safeTop, notch.height)
        )
    }

    /// Collapsed pill: exact top-center notch place (real or synthetic).
    func collapsedFrame(followActive: Bool, contentWidth: CGFloat) -> NSRect {
        let geo = primaryGeometry(followActive: followActive)
        let notch = geo.notchRect
        // Notch Macs: flush with the housing (no side ears, no height gap) so the pill reads as part of the notch.
        // Non-notch Macs keep the synthetic-notch pill unchanged.
        // The hardware notch is a floor on notch Macs; the synthetic one on other Macs may be made narrower.
        let width = max(contentWidth, geo.hasNotch ? notch.width : 100)
        let height = geo.hasNotch ? notch.height : notch.height - 3
        let x = notch.midX - width / 2
        // Flush with the very top of the screen (menu bar / camera row).
        let y = geo.screen.frame.maxY - height
        return NSRect(x: x, y: y, width: width, height: height)
    }

    func expandedFrame(followActive: Bool) -> NSRect {
        let geo = primaryGeometry(followActive: followActive)
        let maxW = geo.screen.visibleFrame.width - 24
        let width = min(BOOTheme.expandedWidth, maxW)
        let height = min(BOOTheme.expandedHeight, geo.screen.visibleFrame.height - 40)
        let x = geo.notchRect.midX - width / 2
        // Drop just below the (real or fake) notch strip.
        let y = geo.screen.frame.maxY - height - geo.notchRect.height
        return NSRect(x: x, y: y, width: width, height: height)
    }
}
