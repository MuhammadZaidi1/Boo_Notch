import AppKit
import SwiftUI
import SwiftData

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var container: DependencyContainer { DependencyContainer.shared }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(container.preferences.showDockIcon ? .regular : .accessory)
        container.bootstrap()
        container.notchWindowController.showCollapsed(animated: false)
        container.hotkeyManager.registerDefault()
        container.focusTimerEngine.restoreIfNeeded()
        container.systemActivityMonitor.start()
        Task {
            await container.requestFirstLaunchPermissions()
            await container.calendarSyncService.refreshIfAuthorized()
            await container.usageAggregator.refreshAll()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        container.focusTimerEngine.persist()
        container.keepAwakeManager.stop()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        container.notchWindowController.showCollapsed(animated: false)
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
