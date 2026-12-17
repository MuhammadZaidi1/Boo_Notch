import SwiftUI

struct WhatsNewView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What's New").font(.largeTitle.bold())
            Text("BOO 1.0.0").font(.title2.bold())
            Text(Date.now, format: .dateTime.month().day().year())
                .foregroundStyle(.secondary)

            change("new", "Native notch companion with collapsed pill and expanded workspace")
            change("new", "Pixel companion, Buddy Pass, and colored Plan/Focus/Notepad/Calendar cards")
            change("new", "Focus timer with calm pause / timed breaks and lock-sleep handling")
            change("new", "Apple EventKit and ICS subscription links (Google, Outlook, Apple)")
            change("new", "Codex / Claude / Cursor usage meter framework with honest unavailable states")
            change("new", "Keep Awake with documented lid-closed limitations")
            change("better", "Settings open as a full native window with sidebar sections")
            change("fixed", "Timer uses timestamps — UI refresh does not define elapsed time")
        }
    }

    private func change(_ kind: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(kind.uppercased())
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(BOOTheme.accent.opacity(0.25)))
            Text(text)
        }
    }
}

struct AboutSettingsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Support / About").font(.largeTitle.bold())
            LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
            LabeledContent("Build", value: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1")
            Text("Contact Support: configure a project email to enable a prefilled composer. Until then, use Copy diagnostics from export.")
                .foregroundStyle(.secondary)
            Link("Privacy policy (configure URL)", destination: URL(string: "https://example.com/boo-privacy")!)
                .disabled(true)
            Divider()
            Button("Quit BOO", role: .destructive) { NSApp.terminate(nil) }
        }
    }
}
