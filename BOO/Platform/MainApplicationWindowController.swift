import AppKit
import SwiftUI

@MainActor
final class MainApplicationWindowController: NSObject {
    private var window: NSWindow?
    private var hosting: NSHostingView<AnyView>?
    /// Called before Settings is shown (collapse notch, etc.).
    var onWillShow: (() -> Void)?

    func attach(rootView: AnyView) {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 880, height: 620),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "BOO Settings"
        window.minSize = NSSize(width: 560, height: 420)
        window.center()
        window.isReleasedWhenClosed = false
        // Above the notch panel (statusBar level)
        window.level = .statusBar + 1
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        let host = NSHostingView(rootView: rootView)
        window.contentView = host
        self.window = window
        self.hosting = host
    }

    func show() {
        onWillShow?()
        guard let window else { return }
        window.level = .statusBar + 1
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
    }
}
