import SwiftUI

struct BuddyPassView: View {
    @EnvironmentObject var companionStore: CompanionStore
    @EnvironmentObject var buddyPass: BuddyPassService
    var onClose: (() -> Void)?
    @State private var saveMessage: String?

    var body: some View {
        let snap = buddyPass.snapshot()
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("BOO / BUDDY PASS")
                    .font(BOOTheme.pixelLabel)
                    .foregroundStyle(BOOTheme.secondaryText)
                Spacer()
                Text(snap.buddyNumber)
                    .font(BOOTheme.pixelLabel)
                    .foregroundStyle(BOOTheme.accent)
                Button {
                    onClose?()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(BOOTheme.secondaryText)
                }
                .buttonStyle(.plain)
                .help("Close Buddy Pass")
                .keyboardShortcut(.cancelAction)
            }
            HStack(alignment: .top, spacing: 20) {
                CompanionView(size: 96)
                VStack(alignment: .leading, spacing: 6) {
                    Text(snap.name)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(BOOTheme.primaryText)
                    Text("LIVES IN YOUR NOTCH")
                        .font(BOOTheme.pixelLabel)
                        .foregroundStyle(BOOTheme.secondaryText)
                    Text(snap.status)
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundStyle(BOOTheme.accent)
                        .padding(.top, 6)
                }
                Spacer()
            }
            Divider().overlay(BOOTheme.panelBorder)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                metric("Together", "\(snap.daysTogether) days")
                metric("Tasks Fed", "\(snap.tasksFed)")
                metric("Focused", format(snap.focusedSeconds))
                metric("Meetings Survived", "\(snap.meetingsSurvived)")
            }
            HStack {
                Button("Copy Image") {
                    buddyPass.copyImage()
                    saveMessage = "Copied to clipboard"
                }
                Button("Save Image") {
                    if buddyPass.saveImage() {
                        saveMessage = "Saved"
                    } else {
                        saveMessage = "Save cancelled or failed"
                    }
                }
                if let saveMessage {
                    Text(saveMessage)
                        .font(.caption)
                        .foregroundStyle(BOOTheme.secondaryText)
                }
                Spacer()
                Button("Close") { onClose?() }
                    .keyboardShortcut(.defaultAction)
            }
            .buttonStyle(.bordered)
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(BOOTheme.panelBackground)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(BOOTheme.panelBorder))
        )
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(BOOTheme.secondaryText)
            Text(value)
                .font(.system(size: 16, weight: .semibold, design: .monospaced))
                .foregroundStyle(BOOTheme.primaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.04)))
    }

    private func format(_ seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }
}
