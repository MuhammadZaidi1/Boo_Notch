import SwiftUI
import AppKit

struct CalendarSettingsView: View {
    @EnvironmentObject var calendarSync: CalendarSyncService
    @EnvironmentObject var preferences: AppPreferences
    @State private var appleStatus = "…"

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Calendar").font(.largeTitle.bold())
            Text("The notch calendar always works. Connect sources to see their events in it — BOO only reads, and combines every source into one view without duplicates.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            summary
            Form {
                appleSection
                icsSection
                displaySection
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
        }
        .task {
            await calendarSync.refreshAppleState()
            await refreshApple()
        }
    }

    // MARK: summary

    private var summary: some View {
        HStack(spacing: 10) {
            Image(systemName: "calendar.badge.checkmark").font(.title2).foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(connectedCount) source\(connectedCount == 1 ? "" : "s") connected · \(calendarSync.events.count) events")
                    .font(.headline)
                Text(calendarSync.lastRefresh.map { "Updated \($0.formatted(.relative(presentation: .named)))" } ?? "Not refreshed yet")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if calendarSync.isRefreshing { ProgressView().controlSize(.small) }
            Button("Refresh now") { Task { await calendarSync.refreshIfAuthorized() } }
                .disabled(calendarSync.isRefreshing)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.accentColor.opacity(0.1)))
    }

    private var connectedCount: Int {
        calendarSync.feedSlots.count + (calendarSync.appleConnected ? 1 : 0)
    }

    // MARK: Apple

    private var appleSection: some View {
        Section {
            statusRow(label: "Status", text: appleStatusText, good: calendarSync.appleConnected)
            Text("Reads every calendar in the macOS Calendar app, including Google and Outlook accounts added in Internet Accounts.")
                .font(.caption).foregroundStyle(.secondary)
            if appleStatus == "denied" {
                Button("Open Privacy Settings") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
                }
            } else if !calendarSync.appleConnected {
                Button("Allow Calendar & Reminders Access") {
                    Task {
                        await calendarSync.connectApple()
                        _ = await calendarSync.reminders.requestAccess()
                        await refreshApple()
                    }
                }
            }
        } header: { Text("This Mac (Apple Calendar)") }
    }

    private var appleStatusText: String {
        switch appleStatus {
        case "connected": return "Connected"
        case "denied", "restricted": return "Access denied in System Settings"
        case "notDetermined": return "Not connected"
        default: return appleStatus == "…" ? "Checking…" : "Limited access"
        }
    }

    private func refreshApple() async { appleStatus = await calendarSync.apple.connectionStatus() }

    // MARK: ICS

    private var icsSection: some View {
        Section {
            ForEach(ICSSlot.allCases) { slot in
                ICSFeedRow(slot: slot)
            }
        } header: { Text("ICS subscription links") } footer: {
            Text("Paste a calendar’s ICS (or webcal://) link. BOO checks the link before saving, refreshes it every 15 minutes, and merges it with your other calendars.")
        }
    }

    // MARK: display

    private var displaySection: some View {
        Section("Meetings") {
            Picker("Notify before a meeting", selection: $preferences.meetingLeadMinutes) {
                ForEach([1, 5, 10, 15, 30, 60], id: \.self) { m in Text("\(m) min").tag(m) }
            }
            Toggle("Show event titles in the notch", isOn: $preferences.showEventTitles)
        }
    }

    private func statusRow(label: String, text: String, good: Bool) -> some View {
        LabeledContent(label) {
            HStack(spacing: 6) {
                Circle().fill(good ? Color.green : Color.secondary.opacity(0.5)).frame(width: 8, height: 8)
                Text(text)
            }
        }
    }
}

private struct ICSFeedRow: View {
    let slot: ICSSlot
    @EnvironmentObject var calendarSync: CalendarSyncService
    @State private var url = ""
    @State private var busy = false
    @State private var error: String?

    private var connected: Bool { calendarSync.feedSlots.contains(slot) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(slot.title, systemImage: slot.icon).font(.headline)
                Spacer()
                if connected {
                    let n = calendarSync.feedCounts[slot] ?? 0
                    Label("\(n) events", systemImage: "checkmark.circle.fill").foregroundStyle(.green).font(.caption)
                }
            }
            Text(slot.steps).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if connected {
                HStack {
                    Text(maskedURL).font(.caption.monospaced()).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Button("Remove", role: .destructive) { Task { await calendarSync.removeICSFeed(slot) } }
                }
            } else {
                HStack {
                    TextField(slot.placeholder, text: $url).textFieldStyle(.roundedBorder)
                        .onSubmit(add)
                    Button(busy ? "Checking…" : "Subscribe", action: add)
                        .disabled(busy || url.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                if let help = slot.helpURL {
                    Button("Where do I find this link?") { NSWorkspace.shared.open(help) }.buttonStyle(.link).font(.caption)
                }
            }
            if let msg = error ?? calendarSync.feedErrors[slot] {
                Label(msg, systemImage: "exclamationmark.triangle.fill").font(.caption).foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
    }

    private var maskedURL: String {
        guard let u = calendarSync.ics.feedURL(slot), let host = URL(string: u)?.host else { return "Connected" }
        return "\(host)/…"  // feed URLs embed a secret token; never show it
    }

    private func add() {
        busy = true; error = nil
        Task {
            do { try await calendarSync.addICSFeed(url, slot: slot); url = "" }
            catch { self.error = error.localizedDescription }
            busy = false
        }
    }
}
