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
                button.image = BOOIcon.image(size: 18)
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
}
