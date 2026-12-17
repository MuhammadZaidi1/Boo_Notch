import AppKit
import SwiftUI

@MainActor
final class MenuBarStatusController: NSObject {
    private var statusItem: NSStatusItem?
    private let onOpenSettings: () -> Void
    private let usage: () -> [UsageSnapshot]
    private var look: CompanionLook = .boo

    init(usage: @escaping () -> [UsageSnapshot], onOpenSettings: @escaping () -> Void) {
        self.usage = usage
        self.onOpenSettings = onOpenSettings
        super.init()
    }

    /// Static render of the same companion the notch animates, so the two never drift apart.
    func updateIcon(look: CompanionLook) {
        // Runs on every companion change (mood too); only a new look needs a fresh render.
        guard look != self.look else { return } // setVisible draws the current look when the item is created
        self.look = look
        statusItem?.button?.image = BOOIcon.image(size: 18, look: look)
    }

    func setVisible(_ visible: Bool) {
        if visible {
            guard statusItem == nil else { return }
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            if let button = item.button {
                button.image = BOOIcon.image(size: 18, look: look)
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

    /// Left- and right-click open the same dropdown; neither touches the notch.
    @objc private func handleClick(_ sender: Any?) { showMenu() }

    private func showMenu() {
        let menu = NSMenu()
        let snaps = usage()
        for snap in snaps {
            let item = NSMenuItem()
            let host = NSHostingView(rootView: UsageSectionView(snap: snap).padding(.horizontal, 14).padding(.vertical, 8).frame(width: 260, alignment: .leading))
            host.frame = NSRect(origin: .zero, size: host.fittingSize)
            item.view = host
            menu.addItem(item)
            menu.addItem(.separator())
        }
        if !snaps.isEmpty { menu.addItem(makeItem("Usage Details…", #selector(openSettings))) }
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

    @objc private func openSettings() { onOpenSettings() }
    @objc private func quitApp() { NSApp.terminate(nil) }
}
