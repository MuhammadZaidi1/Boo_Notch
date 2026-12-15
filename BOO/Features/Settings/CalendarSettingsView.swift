import SwiftUI

struct CalendarSettingsView: View {
    @EnvironmentObject var calendarSync: CalendarSyncService
    @EnvironmentObject var preferences: AppPreferences
    @State private var icsURL = ""
    @State private var appleStatus = "…"
    @State private var googleStatus = "…"
    @State private var icsStatus = "…"

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Calendar").font(.largeTitle.bold())
            Text("Connecting calendars is optional. BOO only reads events — it never creates, edits, or deletes them. macOS may show separate permission dialogs for Calendar and Reminders.")
                .foregroundStyle(.secondary)

            Form {
                Section("Apple Calendar (EventKit)") {
                    LabeledContent("Status", value: appleStatus)
                    Text("Includes Google and Outlook calendars added in Internet Accounts.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("Connect Calendar & Reminders") {
                        Task {
                            await calendarSync.connectApple()
                            _ = await calendarSync.reminders.requestAccess()
                            await refreshStatuses()
                        }
                    }
                }
                Section("Google Calendar (direct OAuth)") {
                    LabeledContent("Status", value: googleStatus)
                    Text("Requires BOO_GOOGLE_CLIENT_ID or Keychain google.oauth.clientID. Tokens stored in Keychain.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("Connect Google OAuth") { calendarSync.connectGoogle() }
                    Button("Disconnect Google") {
                        try? calendarSync.google.disconnect()
                        Task { await refreshStatuses() }
                    }
                }
                Section("Private iCal feed") {
                    LabeledContent("Status", value: icsStatus)
                    TextField("https://…/calendar.ics", text: $icsURL)
                    Button("Add ICS feed") {
                        Task {
                            await calendarSync.setICSFeed(icsURL)
                            await refreshStatuses()
                        }
                    }
                    Button("Remove ICS feed") {
                        try? calendarSync.ics.removeFeed()
                        Task { await refreshStatuses() }
                    }
                }
                Section("Meeting reminders") {
                    Picker("Lead time", selection: $preferences.meetingLeadMinutes) {
                        ForEach([1, 5, 10, 15, 30, 60], id: \.self) { m in
                            Text("\(m) min").tag(m)
                        }
                    }
                    Toggle("Show event titles", isOn: $preferences.showEventTitles)
                    Button("Refresh calendars") {
                        Task { await calendarSync.refreshIfAuthorized() }
                    }
                }
            }
            .formStyle(.grouped)
        }
        .task { await refreshStatuses() }
    }

    private func refreshStatuses() async {
        appleStatus = await calendarSync.apple.connectionStatus()
        googleStatus = await calendarSync.google.connectionStatus()
        icsStatus = await calendarSync.ics.connectionStatus()
    }
}
