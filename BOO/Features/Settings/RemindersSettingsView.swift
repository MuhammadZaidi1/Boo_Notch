import SwiftUI
import EventKit

struct RemindersSettingsView: View {
    @EnvironmentObject var calendarSync: CalendarSyncService
    var body: some View { RemindersSettingsBody(reminders: calendarSync.reminders) }
}

private struct RemindersSettingsBody: View {
    @ObservedObject var reminders: RemindersProvider
    @EnvironmentObject var preferences: AppPreferences
    @EnvironmentObject var taskService: TaskService
    @State private var syncedCount: Int?
    private var allSelected: Bool { preferences.enabledReminderListIDs.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Reminders").font(.largeTitle.bold())
            Text("BOO shows your Apple Reminders in the notch. Categories are your Reminders lists (Work, Home, Groceries…); pick which ones appear.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Form {
                Section("Access") {
                    LabeledContent("Status", value: statusText)
                    if let err = reminders.errorMessage { Text(err).font(.caption).foregroundStyle(.red) }
                    if reminders.status == "denied" || reminders.status == "restricted" || reminders.status == "writeOnly" {
                        Text("macOS is blocking BOO. Open System Settings → Privacy & Security → Reminders and switch BOO on (choose Full Access), then come back — BOO rechecks automatically.")
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        Button("Open Privacy Settings") {
                            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Reminders")!)
                        }
                    } else if reminders.status != "connected" {
                        Button("Allow Reminders access") {
                            Task { _ = await reminders.requestAccess(); await reminders.reload(listIDs: preferences.enabledReminderListIDs) }
                        }
                    }
                    if !reminders.diagnostics.isEmpty { Text(reminders.diagnostics).font(.caption.monospaced()).foregroundStyle(.secondary) }
                    HStack {
                        Button("Check again") { Task { await reminders.reload(listIDs: preferences.enabledReminderListIDs) } }
                        if reminders.status != "connected" || reminders.errorMessage != nil {
                            Button("Reset permission & ask again") {
                                Task { await reminders.resetPermissionAndAsk(); reminders.loadLists() }
                            }
                        }
                    }
                    if reminders.status != "connected" {
                        Text("Still not working after allowing it? Each reinstall of this unsigned build looks like a new app to macOS, so an older “Allow” can go stale. “Reset permission & ask again” clears only BOO’s Reminders entry and shows the prompt again — choose Allow Full Access. If no prompt appears, quit and reopen BOO once.")
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    Text("To see reminders from your iPhone: turn on iCloud → Reminders on both devices (same Apple ID). Lists marked “iCloud” sync; “On My Mac” lists stay local. Changes appear here when BOO is opened or within moments of syncing.")
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                if reminders.status == "connected" {
                    Section {
                        Toggle("Only today’s reminders", isOn: $preferences.remindersTodayOnly)
                    } footer: {
                        Text("Shows reminders due today plus overdue ones. Undated and future reminders stay in Reminders but are hidden here.")
                    }
                    Section {
                        Toggle("All lists", isOn: Binding(
                            get: { allSelected },
                            set: { if $0 { preferences.enabledReminderListIDs = [] } else { preferences.enabledReminderListIDs = reminders.lists.map(\.calendarIdentifier) } }
                        ))
                        ForEach(reminders.lists, id: \.calendarIdentifier) { list in
                            Toggle(isOn: Binding(
                                get: { allSelected || preferences.enabledReminderListIDs.contains(list.calendarIdentifier) },
                                set: { toggle(list, on: $0) }
                            )) {
                                Label { Text("\(list.title)  ·  \(list.source.title)") } icon: { Circle().fill(Color(cgColor: list.cgColor)).frame(width: 10, height: 10) }
                            }
                            .disabled(allSelected)
                        }
                    } header: { Text("Lists shown in BOO") } footer: {
                        Text("Selected lists appear in the Reminders card, and are the ones imported when you sync below. New reminders you add in BOO go to the first selected list (or your default list).")
                    }
                    Section {
                        Button("Import open reminders as tasks") {
                            Task {
                                var items = await reminders.fetchOpenReminders(listIDs: preferences.enabledReminderListIDs)
                                if preferences.remindersTodayOnly {
                                    let end = Calendar.current.startOfDay(for: Date()).addingTimeInterval(86_400)
                                    items = items.filter { ($0.due ?? .distantFuture) < end }
                                }
                                for i in items {
                                    taskService.upsertReminderTask(sourceRecordID: i.id, sourceListID: i.listID, title: i.title, isCompleted: false)
                                }
                                syncedCount = items.count
                            }
                        }
                        if let n = syncedCount { Text("Imported \(n) reminder\(n == 1 ? "" : "s"). Checking one off in BOO also completes it in Reminders.").font(.caption).foregroundStyle(.secondary) }
                    } header: { Text("Tasks") } footer: {
                        Text("Optional: copies reminders into your task list so you can focus on them.")
                    }
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
            .onAppear { reminders.loadLists() }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in reminders.loadLists() }
        }
    }

    private var statusText: String {
        switch reminders.status {
        case "connected": return "Connected"
        case "denied": return "Access denied"
        case "restricted": return "Restricted by system policy"
        case "writeOnly": return "Write-only (needs Full Access)"
        default: return "Not connected"
        }
    }

    private func toggle(_ list: EKCalendar, on: Bool) {
        if on { preferences.enabledReminderListIDs.append(list.calendarIdentifier) }
        else { preferences.enabledReminderListIDs.removeAll { $0 == list.calendarIdentifier } }
    }
}
