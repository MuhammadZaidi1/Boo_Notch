import SwiftUI

/// Month calendar that is always usable; connected sources only add events to it.
struct CalendarCardView: View {
    @EnvironmentObject var calendarSync: CalendarSyncService
    @EnvironmentObject var meeting: MeetingStateCoordinator
    @EnvironmentObject var preferences: AppPreferences
    @EnvironmentObject var container: DependencyContainer

    @State private var month = Calendar.current.startOfMonth(for: Date())
    @State private var selected = Calendar.current.startOfDay(for: Date())

    private var cal: Calendar { .current }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            header
            weekdayRow
            grid
            Divider().overlay(BOOTheme.ink.opacity(0.18))
            agenda
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: BOOTheme.cardCorner).fill(BOOTheme.calendarCard))
        .foregroundStyle(BOOTheme.ink)
    }

    // MARK: header

    private var header: some View {
        HStack(spacing: 6) {
            Text(month, format: .dateTime.month(.wide).year())
                .font(.system(size: 13, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            navButton("chevron.left", label: "Previous month") { shift(-1) }
            Button("Today") {
                withAnimation(.easeInOut(duration: 0.2)) {
                    month = cal.startOfMonth(for: Date())
                    selected = cal.startOfDay(for: Date())
                }
            }
            .buttonStyle(.plain)
            .font(.system(size: 10, weight: .bold))
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(Capsule().fill(Color.white.opacity(0.5)))
            navButton("chevron.right", label: "Next month") { shift(1) }
        }
    }

    private func navButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 10, weight: .bold)).frame(width: 20, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func shift(_ delta: Int) {
        withAnimation(.easeInOut(duration: 0.2)) {
            month = cal.date(byAdding: .month, value: delta, to: month) ?? month
        }
    }

    // MARK: grid

    private var weekdayRow: some View {
        HStack(spacing: 0) {
            ForEach(Array(orderedWeekdaySymbols.enumerated()), id: \.offset) { _, s in
                Text(s).font(.system(size: 9, weight: .bold)).foregroundStyle(BOOTheme.inkSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var orderedWeekdaySymbols: [String] {
        let s = cal.veryShortStandaloneWeekdaySymbols
        let first = cal.firstWeekday - 1
        return Array(s[first...] + s[..<first])
    }

    private var days: [Date?] {
        let range = cal.range(of: .day, in: .month, for: month) ?? 1..<31
        let lead = (cal.component(.weekday, from: month) - cal.firstWeekday + 7) % 7
        var out: [Date?] = Array(repeating: nil, count: lead)
        for d in range { out.append(cal.date(byAdding: .day, value: d - 1, to: month)) }
        while out.count % 7 != 0 { out.append(nil) }
        return out
    }

    private var eventDays: Set<Date> {
        var set = Set<Date>()
        for e in calendarSync.events {
            var d = cal.startOfDay(for: e.startAt)
            let last = cal.startOfDay(for: e.endAt.addingTimeInterval(e.isAllDay ? -1 : 0))
            var guardN = 0
            while d <= max(last, cal.startOfDay(for: e.startAt)), guardN < 31 {
                set.insert(d)
                d = cal.date(byAdding: .day, value: 1, to: d) ?? last.addingTimeInterval(86400)
                guardN += 1
            }
        }
        return set
    }

    private var grid: some View {
        let marks = eventDays
        let cols = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
        return LazyVGrid(columns: cols, spacing: 0) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                if let day { dayCell(day, hasEvents: marks.contains(day)) } else { Color.clear.frame(height: 17) }
            }
        }
    }

    private func dayCell(_ day: Date, hasEvents: Bool) -> some View {
        let isToday = cal.isDateInToday(day)
        let isSelected = cal.isDate(day, inSameDayAs: selected)
        return Button {
            withAnimation(.easeOut(duration: 0.15)) { selected = day }
        } label: {
            ZStack {
                if isToday {
                    Circle().fill(BOOTheme.ink).frame(width: 17, height: 17)
                } else if isSelected {
                    Circle().strokeBorder(BOOTheme.ink, lineWidth: 1.5).frame(width: 17, height: 17)
                }
                Text("\(cal.component(.day, from: day))")
                    .font(.system(size: 10, weight: isToday || isSelected ? .bold : .medium))
                    .foregroundStyle(isToday ? Color.white : BOOTheme.ink)
                if hasEvents {
                    Circle().fill(isToday ? Color.white : BOOTheme.ink).frame(width: 3, height: 3).offset(y: 6.5)
                }
            }
            .frame(maxWidth: .infinity).frame(height: 17)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted) + (hasEvents ? ", has events" : ""))
    }

    // MARK: agenda

    private var agenda: some View {
        let dayEvents = calendarSync.events(on: selected)
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(selected, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                    .font(.system(size: 11, weight: .bold))
                Spacer()
                if calendarSync.isRefreshing {
                    ProgressView().controlSize(.mini)
                }
            }
            if dayEvents.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text(calendarSync.hasAnySource ? "Nothing scheduled" : "No calendars connected yet")
                        .font(.system(size: 11, weight: .medium)).foregroundStyle(BOOTheme.inkSecondary)
                    if !calendarSync.hasAnySource {
                        Button {
                            container.mainWindowController.show()
                        } label: {
                            Text("Add a calendar in Settings →").font(.system(size: 10, weight: .bold)).underline()
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 0)
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 4) {
                        ForEach(dayEvents) { event in eventRow(event) }
                    }
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func eventRow(_ event: CalendarEventDTO) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(event.isAllDay ? "All day" : event.startAt.formatted(.dateTime.hour().minute()))
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(BOOTheme.inkSecondary)
                .frame(width: 44, alignment: .leading)
            Text(preferences.showEventTitles ? event.title : "Busy")
                .font(.system(size: 11, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if event.meetingURL != nil, event.endAt > Date() {
                Button("Join") { meeting.join(event) }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background(Capsule().fill(BOOTheme.ink)).foregroundStyle(Color.white)
            }
        }
        .padding(.horizontal, 6).padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.4)))
    }
}

private extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        self.date(from: dateComponents([.year, .month], from: date)) ?? date
    }
}
