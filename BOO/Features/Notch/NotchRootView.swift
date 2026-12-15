import SwiftUI
import AppKit

struct NotchRootView: View {
    @EnvironmentObject var container: DependencyContainer
    @EnvironmentObject var preferences: AppPreferences
    @State private var expanded = false

    var body: some View {
        Group {
            if expanded {
                ExpandedNotchView()
            } else {
                CollapsedNotchView()
                    .contentShape(Capsule())
                    .onTapGesture {
                        container.notchWindowController.showExpanded()
                    }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.clear)
        // Hover expand/collapse is owned by NotchWindowController's NSTrackingArea
        // so it doesn't flicker when the pointer crosses SwiftUI child views.
        .onReceive(NotificationCenter.default.publisher(for: .booNotchExpansionChanged)) { note in
            expanded = (note.object as? Bool) ?? false
        }
        .onAppear {
            expanded = container.notchWindowController.isExpanded
        }
    }
}
