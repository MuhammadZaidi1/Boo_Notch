import AppKit
import SwiftUI

@MainActor
final class NotchWindowController: NSObject {
    private let screenGeometry: ScreenGeometryProvider
    private let preferences: AppPreferences
    private let screenCapturePrivacy: ScreenCapturePrivacyManager
    private var panel: NSPanel?
    private var hosting: NSHostingView<AnyView>?
    private(set) var isExpanded = false
    private var displayObserver: NSObjectProtocol?
    private var hoverExpandTask: Task<Void, Never>?
    private var trackingArea: NSTrackingArea?

    var panelWindow: NSPanel? { panel }

    init(
        screenGeometry: ScreenGeometryProvider,
        preferences: AppPreferences,
        screenCapturePrivacy: ScreenCapturePrivacyManager
    ) {
        self.screenGeometry = screenGeometry
        self.preferences = preferences
        self.screenCapturePrivacy = screenCapturePrivacy
        super.init()
        displayObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.reposition() }
        }
    }

    func attach(rootView: AnyView) {
        if panel == nil {
            let panel = KeyablePanel(
                contentRect: screenGeometry.collapsedFrame(followActive: preferences.followActiveDisplay, contentWidth: 180),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = true
            panel.level = .floating
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            panel.isMovableByWindowBackground = false
            panel.hidesOnDeactivate = false
            panel.becomesKeyOnlyIfNeeded = true
            panel.acceptsMouseMovedEvents = true
            panel.ignoresMouseEvents = false
            self.panel = panel
        }
        let host = NSHostingView(rootView: rootView)
        host.frame = panel!.contentView!.bounds
        host.autoresizingMask = [.width, .height]
        panel?.contentView = host
        hosting = host
        installHoverTracking()
        applySharingPolicy()
    }

    private func installHoverTracking() {
        guard let content = panel?.contentView else { return }
        if let trackingArea {
            content.removeTrackingArea(trackingArea)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        content.addTrackingArea(area)
        trackingArea = area
    }

    @objc func mouseEntered(_ event: NSEvent) {
        hoverExpandTask?.cancel()
        guard preferences.openOnHover else { return }
        if isExpanded { return }
        let delayMs = max(50, preferences.hoverDelayMs)
        hoverExpandTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(delayMs) * 1_000_000)
            guard !Task.isCancelled, preferences.openOnHover, !isExpanded else { return }
            showExpanded()
        }
    }

    @objc func mouseExited(_ event: NSEvent) {
        hoverExpandTask?.cancel()
        guard preferences.openOnHover, isExpanded else {
            hoverExpandTask = nil
            return
        }
        let delayMs = max(120, preferences.hoverDelayMs * 0.45)
        hoverExpandTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(delayMs) * 1_000_000)
            guard !Task.isCancelled, preferences.openOnHover, isExpanded else { return }
            if isEditingText() { return }
            // Pointer may have re-entered during the delay.
            if let panel, NSMouseInRect(NSEvent.mouseLocation, panel.frame, false) { return }
            showCollapsed()
        }
    }

    private func isEditingText() -> Bool {
        guard let responder = panel?.firstResponder else { return false }
        if responder is NSTextView || responder is NSText || responder is NSTextField { return true }
        let name = String(describing: type(of: responder))
        return name.contains("FieldEditor") || name.contains("TextView") || name.contains("TextField")
    }

    func showCollapsed() {
        isExpanded = false
        hoverExpandTask?.cancel()
        guard let panel else { return }
        panel.styleMask.insert(.nonactivatingPanel)
        panel.becomesKeyOnlyIfNeeded = true
        let frame = screenGeometry.collapsedFrame(
            followActive: preferences.followActiveDisplay,
            contentWidth: 180
        )
        panel.setFrame(frame, display: true)
        panel.orderFrontRegardless()
        if panel.isKeyWindow {
            panel.resignKey()
        }
        installHoverTracking()
        NotificationCenter.default.post(name: .booNotchExpansionChanged, object: false)
    }

    func showExpanded() {
        isExpanded = true
        hoverExpandTask?.cancel()
        guard let panel else { return }
        let frame = screenGeometry.expandedFrame(followActive: preferences.followActiveDisplay)
        panel.styleMask.remove(.nonactivatingPanel)
        panel.becomesKeyOnlyIfNeeded = false
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = preferences.reduceMotion ? 0.05 : 0.22
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().setFrame(frame, display: true)
        } completionHandler: { [weak self] in
            Task { @MainActor in
                self?.installHoverTracking()
            }
        }
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        panel.orderFrontRegardless()
        installHoverTracking()
        NotificationCenter.default.post(name: .booNotchExpansionChanged, object: true)
    }

    func toggleExpanded() {
        if isExpanded { showCollapsed() } else { showExpanded() }
    }

    func reposition() {
        if isExpanded { showExpanded() } else { showCollapsed() }
    }

    func applySharingPolicy() {
        guard let panel else { return }
        screenCapturePrivacy.apply(to: panel, hide: preferences.hideFromScreenCapture)
    }

    func stepAsideForFullScreen(_ active: Bool) {
        guard let panel else { return }
        if active {
            panel.alphaValue = 0
            panel.ignoresMouseEvents = true
        } else {
            panel.alphaValue = 1
            panel.ignoresMouseEvents = false
        }
    }
}

final class KeyablePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

extension Notification.Name {
    static let booNotchExpansionChanged = Notification.Name("booNotchExpansionChanged")
}
