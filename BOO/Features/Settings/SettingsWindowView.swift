import SwiftUI

struct SettingsWindowView: View {
    @State private var section: SettingsSection = .general

    var body: some View {
        GeometryReader { geo in
            let narrow = geo.size.width < 820
            let sidebarWidth: CGFloat = narrow ? 168 : 220

            HStack(spacing: 0) {
                sidebar(width: sidebarWidth)
                    .frame(width: sidebarWidth)
                    .frame(maxHeight: .infinity)
                    .background(Color(nsColor: .controlBackgroundColor))

                Divider()

                ScrollView {
                    detail
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(narrow ? 16 : 24)
                        .frame(minWidth: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(nsColor: .windowBackgroundColor))
                .id(section)
            }
        }
        .frame(minWidth: 720, minHeight: 520)
        .booDisableWritingTools()
    }

    private func sidebar(width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("BOO")
                .font(.headline)
                .padding(.horizontal, 14)
                .padding(.top, 14)
                .padding(.bottom, 10)

            ScrollView {
                VStack(spacing: 2) {
                    ForEach(SettingsSection.allCases) { item in
                        Button {
                            section = item
                        } label: {
                            Label {
                                Text(item.rawValue)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            } icon: {
                                Image(systemName: item.icon)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(section == item ? Color.accentColor.opacity(0.18) : Color.clear)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(section == item ? Color.primary : Color.secondary)
                    }
                }
                .padding(.horizontal, 6)
            }

            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch section {
        case .general: GeneralSettingsView()
        case .focus: FocusSettingsView()
        case .tasks: TasksSettingsView()
        case .calendar: CalendarSettingsView()
        case .reminders: RemindersSettingsView()
        case .companion: CompanionSettingsView()
        case .buddyPass: BuddyPassSettingsView()
        case .providers: ProviderSettingsView()
        case .keepAwake: KeepAwakeSettingsView()
        case .privacy: PrivacySettingsView()
        case .whatsNew: WhatsNewView()
        case .about: AboutSettingsView()
        }
    }
}
