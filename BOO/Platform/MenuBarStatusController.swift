import AppKit

@MainActor
final class MenuBarStatusController: NSObject {
    private var statusItem: NSStatusItem?
    private let onToggleNotch: () -> Void
    private let onOpenSettings: () -> Void

    init(onToggleNotch: @escaping () -> Void, onOpenSettings: @escaping () -> Void) {
        self.onToggleNotch = onToggleNotch
        self.onOpenSettings = onOpenSettings
        super.init()
    }

    func setVisible(_ visible: Bool) {
        if visible {
            guard statusItem == nil else { return }
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            if let button = item.button {
                button.image = Self.booMenuIcon()
                button.image?.isTemplate = false
                button.imagePosition = .imageOnly
                button.toolTip = "BOO"
                button.target = self
                button.action = #selector(handleClick(_:))
                button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            }
            statusItem = item
        } else if let item = statusItem {
            NSStatusBar.system.removeStatusItem(item)
            statusItem = nil
        }
    }

    @objc private func handleClick(_ sender: Any?) {
        guard let event = NSApp.currentEvent else {
            onToggleNotch()
            return
        }
        if event.type == .rightMouseUp {
            showMenu()
        } else {
            onToggleNotch()
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        menu.addItem(makeItem("Toggle Notch", #selector(toggleNotch)))
        menu.addItem(makeItem("Settings…", #selector(openSettings)))
        menu.addItem(.separator())
        menu.addItem(makeItem("Quit BOO", #selector(quitApp)))
        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        statusItem?.menu = nil
    }

    private func makeItem(_ title: String, _ sel: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: sel, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func toggleNotch() { onToggleNotch() }
    @objc private func openSettings() { onOpenSettings() }
    @objc private func quitApp() { NSApp.terminate(nil) }

    /// Small pixel buddy icon for the menu bar extras area.
    private static func booMenuIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let inset = rect.insetBy(dx: 1, dy: 1)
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
