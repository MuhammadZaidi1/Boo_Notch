import SwiftUI
import SwiftData

@main
struct BOOApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var container = DependencyContainer.shared

    var body: some Scene {
        Settings {
            EmptyView()
        }
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") {
                    container.mainWindowController.show()
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}
