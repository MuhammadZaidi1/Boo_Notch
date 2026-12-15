import SwiftUI

struct CalendarCardView: View {
    @EnvironmentObject var calendarSync: CalendarSyncService
    @EnvironmentObject var meeting: MeetingStateCoordinator
    @EnvironmentObject var preferences: AppPreferences

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Calendar")
                    .font(.system(size: 13, weight: .bold))
                Spacer()
                Text(calendarSync.statusMessage)
                    .font(.system(size: 9, design: .monospaced))
                    .lineLimit(1)
            }
            .foregroundStyle(Color.white.opacity(0.9))

            if let event = calendarSync.nextEvent {
                VStack(alignment: .leading, spacing: 6) {
                    Text(event.startAt, format: .dateTime.hour().minute())
                        .font(BOOTheme.pixelLabel)
                        .foregroundStyle(Color.white.opacity(0.7))
                    Text(preferences.showEventTitles ? event.title : "Upcoming meeting")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.white)
                        .lineLimit(2)
                    Text(countdown(for: event))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(BOOTheme.warning)

                    if case .onCall = meeting.uiState {
                        Button("End meeting") { meeting.endMeeting() }
                            .buttonStyle(.borderedProminent)
                            .tint(.orange)
                    } else if event.meetingURL != nil {
                        Button {
                            meeting.join(event)
                        } label: {
                            Label("JOIN", systemImage: "video.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                    } else {
                        Button {
                            meeting.join(event)
                        } label: {
                            Label("OPEN CALENDAR", systemImage: "calendar")
                        }
                        .buttonStyle(.bordered)
                    }

                    Button("I'm in this meeting") {
                        meeting.markInMeeting(event)
                    }
                    .font(.system(size: 10))
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.white.opacity(0.7))
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.25)))
            } else {
                Text("No upcoming meetings")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.white.opacity(0.65))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            }

            Spacer(minLength: 0)
            Text("Connected calendars are optional · read-only")
                .font(.system(size: 9))
                .foregroundStyle(Color.white.opacity(0.5))
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: BOOTheme.cardCorner).fill(BOOTheme.calendarCard))
        .onAppear {
            // Ensure calendar sync is in environment — injected from container
        }
    }

    private func countdown(for event: CalendarEventDTO) -> String {
        let mins = Int(event.startAt.timeIntervalSinceNow / 60)
        if mins > 0 { return "In \(mins) min" }
        if event.endAt > Date() { return "In progress" }
        return "Ended"
    }
}
