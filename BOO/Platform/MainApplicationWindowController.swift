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
            contentRect: NSRect(x: 0, y: 0, width: 920, height: 660),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "BOO Settings"
        window.minSize = NSSize(width: 720, height: 520)
        window.center()
        window.isReleasedWhenClosed = false
        // Above the floating notch panel
        window.level = .floating + 2
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        let host = NSHostingView(rootView: rootView)
        window.contentView = host
        self.window = window
        self.hosting = host
    }

    func show() {
        onWillShow?()
        guard let window else { return }
        window.level = .floating + 2
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
    }
}
