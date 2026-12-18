import SwiftUI

struct WhatsNewView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What's New").font(.largeTitle.bold())
            Text("BOO 1.0.2").font(.title2.bold())
            Text("December 2026").foregroundStyle(.secondary)

            change("new", "Set your own global shortcut in General; it now works from any app")
            change("new", "Files tab with a drop shelf and AirDrop")
            change("new", "Features page: switch any part of Boo on or off")
            change("new", "Pill colors, width settings, and an option to hide the pill beside the notch")
            change("better", "Far lighter on battery: about 11% → 0.5% CPU with music playing")
            change("better", "Smoother notch open and close, up to 120 Hz on ProMotion")
            change("better", "Instant play, pause and seek; calendar links refresh every minute")
            change("better", "Smaller text in the Reminders card, so more reminders fit")
            change("better", "Lyrics stay in time with the song and open on the current line")
            change("fixed", "The Claude meter no longer shows Unavailable while connected")
            change("fixed", "The global shortcut works when another app is in front")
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
