import SwiftUI

struct RemindersSettingsView: View {
    @EnvironmentObject var calendarSync: CalendarSyncService
    @EnvironmentObject var preferences: AppPreferences
    @EnvironmentObject var taskService: TaskService

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Reminders").font(.largeTitle.bold())
            Text("Completing a linked reminder task in BOO updates the source reminder. Permission is separate from Calendar.")
                .foregroundStyle(.secondary)
            Form {
                LabeledContent("Status", value: calendarSync.reminders.status)
                Button("Request Reminders access") {
                    Task {
                        _ = await calendarSync.reminders.requestAccess()
                        calendarSync.reminders.loadLists()
                    }
                }
                Section("Lists") {
                    ForEach(calendarSync.reminders.lists, id: \.calendarIdentifier) { list in
                        Toggle(list.title, isOn: Binding(
                            get: { preferences.enabledReminderListIDs.contains(list.calendarIdentifier) },
                            set: { on in
                                if on {
                                    preferences.enabledReminderListIDs.append(list.calendarIdentifier)
                                } else {
                                    preferences.enabledReminderListIDs.removeAll { $0 == list.calendarIdentifier }
                                }
                            }
                        ))
                    }
                }
                Button("Sync open reminders as tasks") {
                    Task {
                        let items = await calendarSync.reminders.fetchOpenReminders(listIDs: preferences.enabledReminderListIDs)
                        for item in items {
                            taskService.upsertReminderTask(
                                sourceRecordID: item.id,
                                sourceListID: item.listID,
                                title: item.title,
                                isCompleted: false
                            )
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .onAppear { calendarSync.reminders.loadLists() }
        }
    }
}
