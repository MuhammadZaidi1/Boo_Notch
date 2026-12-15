import AppKit
import Foundation

struct ScreenNotchGeometry: Equatable {
    let screen: NSScreen
    let hasNotch: Bool
    /// Exact camera-housing rect in global screen coordinates (nil on non-notch displays).
    let notchRect: NSRect?
    let notchWidth: CGFloat
    let notchHeight: CGFloat
    let topCenter: CGPoint
    let safeTopInset: CGFloat
}

@MainActor
final class ScreenGeometryProvider {
    func primaryGeometry(followActive: Bool) -> ScreenNotchGeometry {
        let screen = preferredScreen(followActive: followActive)
        return geometry(for: screen)
    }

    /// Prefer the built-in notched display so the pill sits on the camera housing.
    private func preferredScreen(followActive: Bool) -> NSScreen {
        let notched = NSScreen.screens.first { screenNotchRect(for: $0) != nil }
        if followActive,
           let underMouse = NSScreen.screens.first(where: { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) }) {
            // Stay on the notched built-in when possible; only follow if that display has a notch
            // or there is no notched screen at all.
            if screenNotchRect(for: underMouse) != nil || notched == nil {
                return underMouse
            }
        }
        if let notched { return notched }
        for screen in NSScreen.screens {
            if let num = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
               CGDisplayIsBuiltin(CGDirectDisplayID(num.uint32Value)) != 0 {
                return screen
            }
        }
        return NSScreen.main ?? NSScreen.screens.first!
    }

    /// Gap between menu-bar auxiliary areas = hardware notch.
    func screenNotchRect(for screen: NSScreen) -> NSRect? {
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

    func geometry(for screen: NSScreen) -> ScreenNotchGeometry {
        let notch = screenNotchRect(for: screen)
        let frame = screen.frame
        let visible = screen.visibleFrame
        let safeTop = max(0, frame.maxY - visible.maxY)
        let hasNotch = notch != nil
        let notchHeight = notch?.height ?? 0
        let notchWidth = notch?.width ?? 0
        let topCenter: CGPoint
        if let notch {
            topCenter = CGPoint(x: notch.midX, y: frame.maxY)
        } else {
            topCenter = CGPoint(x: frame.midX, y: frame.maxY)
        }
        return ScreenNotchGeometry(
            screen: screen,
            hasNotch: hasNotch,
            notchRect: notch,
            notchWidth: notchWidth,
            notchHeight: notchHeight,
            topCenter: topCenter,
            safeTopInset: max(safeTop, notchHeight)
        )
    }

    /// Collapsed pill sits exactly on the hardware notch (slightly wider so edges are visible).
    func collapsedFrame(followActive: Bool, contentWidth: CGFloat) -> NSRect {
        let geo = primaryGeometry(followActive: followActive)
        if let notch = geo.notchRect {
            let clearance: CGFloat = 10
            let width = max(contentWidth, notch.width + clearance * 2)
            let height = max(BOOTheme.collapsedHeight, notch.height)
            let x = notch.midX - width / 2
            let y = geo.screen.frame.maxY - height
            return NSRect(x: x, y: y, width: width, height: height)
        }
        // Non-notch: centered under the menu bar.
        let width = max(contentWidth, 220)
        let height = BOOTheme.collapsedHeight
        let x = geo.screen.frame.midX - width / 2
        let y = geo.screen.frame.maxY - height - 4
        return NSRect(x: x, y: y, width: width, height: height)
    }

    func expandedFrame(followActive: Bool) -> NSRect {
        let geo = primaryGeometry(followActive: followActive)
        let maxW = geo.screen.visibleFrame.width - 24
        let width = min(BOOTheme.expandedWidth, maxW)
        let height = min(BOOTheme.expandedHeight, geo.screen.visibleFrame.height - 40)
        let centerX = geo.notchRect?.midX ?? geo.screen.frame.midX
        let x = centerX - width / 2
        // Hang from the bottom of the notch / menu bar.
        let y = geo.screen.frame.maxY - height - max(geo.safeTopInset, 8)
        return NSRect(x: x, y: y, width: width, height: height)
    }
}
