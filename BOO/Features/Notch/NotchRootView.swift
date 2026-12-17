import SwiftUI
import AppKit

struct NotchRootView: View {
    @EnvironmentObject var container: DependencyContainer

    var body: some View {
        NotchStage(state: container.notchWindowController.state)
    }
}

/// The window animates its own size. The expanded card sits at its final size inside it and is revealed
/// by the growing window, over a solid underlay, so no intermediate "oval" (the faded pill over a cropped
/// card) is ever drawn: the pill disappears the instant the card mounts, and returns the instant it unmounts.
private struct NotchStage: View {
    @ObservedObject var state: NotchState
    @EnvironmentObject var container: DependencyContainer

    var body: some View {
        // Content is anchored to the window's bottom edge while the card is mounted: the window gains or loses a
        // transparent strip above it during open/close, and the card must not move when that happens.
        ZStack(alignment: state.contentMounted ? .bottom : .top) {
            if state.contentMounted {
                BOOTheme.panelBackground
                ExpandedNotchView()
                    .frame(width: state.expandedSize.width, height: state.expandedSize.height, alignment: .top)
                    .opacity(state.expanded ? 1 : 0)
                    .animation(state.expanded ? .easeOut(duration: 0.16).delay(0.10) : .easeIn(duration: 0.09), value: state.expanded)
                    .allowsHitTesting(state.expanded)
            } else {
                CollapsedNotchView(layout: state)
                    .contentShape(Rectangle())
                    .onTapGesture { container.notchWindowController.showExpanded() }
                    .onDrop(of: [.fileURL], isTargeted: Binding(
                        get: { false },
                        set: { over in
                            guard over, container.preferences.isOn(.files) else { return }
                            UserDefaults.standard.set("files", forKey: "boo.notchTab")
                            container.notchWindowController.showExpanded(fromHover: true)
                        })) { _ in false }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: state.contentMounted ? .bottom : .top)
        .transaction { $0.animation = nil }
        .clipShape(UnevenRoundedRectangle(
            topLeadingRadius: 0,
            bottomLeadingRadius: BOOTheme.panelCorner,
            bottomTrailingRadius: BOOTheme.panelCorner,
            topTrailingRadius: 0,
            style: .continuous))
    }
}
