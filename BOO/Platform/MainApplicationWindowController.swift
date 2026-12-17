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
        // An ordinary window (.normal level): the floating notch panel (.statusBar) stays above it, and other apps
        // order against it the usual way. Only the space behaviour is customised, so it opens where the user is.
        window.level = .normal
        window.collectionBehavior = [.moveToActiveSpace]
        let host = NSHostingView(rootView: rootView)
        window.contentView = host
        self.window = window
        self.hosting = host
    }

    func show() {
        onWillShow?()
        guard let window else { return }
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }
}
