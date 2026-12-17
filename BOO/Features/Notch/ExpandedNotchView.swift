import SwiftUI

struct ExpandedNotchView: View {
    @EnvironmentObject var container: DependencyContainer
    @EnvironmentObject var companionStore: CompanionStore
    @EnvironmentObject var buddyPass: BuddyPassService
    @State private var showBuddyPass = false

    var body: some View {
        ZStack {
            VStack(spacing: 10) {
                header
                GeometryReader { geo in
                    let columns = columnCount(for: geo.size.width)
                    let gridItems = Array(
                        repeating: GridItem(.flexible(minimum: 140), spacing: 10),
                        count: columns
                    )
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVGrid(columns: gridItems, spacing: 10) {
                            TasksCardView()
                                .frame(height: cardMinHeight(columns: columns, height: geo.size.height))
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                            VStack(spacing: 10) {
                                FocusCardView()
                                RemindersCardView(reminders: container.calendarSyncService.reminders)
                            }
                            .frame(height: cardMinHeight(columns: columns, height: geo.size.height))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            NotepadCardView()
                                .frame(height: cardMinHeight(columns: columns, height: geo.size.height))
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                            CalendarCardView()
                                .frame(height: cardMinHeight(columns: columns, height: geo.size.height))
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(maxHeight: .infinity)
                UsageMeterStrip()
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: BOOTheme.panelCorner, style: .continuous)
                    .fill(BOOTheme.panelBackground.opacity(0.96))
                    .overlay(
                        RoundedRectangle(cornerRadius: BOOTheme.panelCorner, style: .continuous)
                            .stroke(BOOTheme.panelBorder, lineWidth: 1)
                    )
            )
            .padding(4)
            .allowsHitTesting(!showBuddyPass)

            if showBuddyPass {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .onTapGesture { showBuddyPass = false }
                BuddyPassView(onClose: { showBuddyPass = false })
                    .environmentObject(companionStore)
                    .environmentObject(buddyPass)
                    .frame(maxWidth: 420)
                    .padding(20)
            }
        }
    }

    private func columnCount(for width: CGFloat) -> Int {
        if width < 520 { return 1 }
        if width < 780 { return 2 }
        return 4
    }

    private func cardMinHeight(columns: Int, height: CGFloat) -> CGFloat {
        let rows = columns == 4 ? 1 : (columns == 2 ? 2 : 4)
        let available = max(height - 8, 140)
        return max(150, available / CGFloat(rows) - 28)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(nsImage: BOOIcon.image(size: 28)).resizable().frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(companionStore.profile?.name ?? "BOO")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(BOOTheme.primaryText)
                Text(companionStore.buddyNumberLabel)
                    .font(BOOTheme.pixelLabel)
                    .foregroundStyle(BOOTheme.secondaryText)
            }
            Spacer()
            Button { showBuddyPass = true } label: {
                Image(systemName: "person.crop.rectangle")
            }
            .help("Buddy Pass")
            .buttonStyle(.plain)
            .foregroundStyle(BOOTheme.accent)

            Button { container.preferences.soundEffects.toggle() } label: {
                Image(systemName: container.preferences.soundEffects ? "speaker.wave.2.fill" : "speaker.slash")
            }
            .help("Sound effects")
            .buttonStyle(.plain)
            .foregroundStyle(BOOTheme.secondaryText)

            Button { container.mainWindowController.show() } label: {
                Image(systemName: "gearshape")
            }
            .help("Settings")
            .buttonStyle(.plain)
            .foregroundStyle(BOOTheme.secondaryText)

            Button {
                showBuddyPass = false
                container.notchWindowController.showCollapsed()
            } label: {
                Image(systemName: "xmark")
            }
            .help("Collapse")
            .buttonStyle(.plain)
            .foregroundStyle(BOOTheme.secondaryText)
        }
    }
}
