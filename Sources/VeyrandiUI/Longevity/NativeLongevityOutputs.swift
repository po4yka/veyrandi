#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeLongevityOutputs: View {
        let session: NativeLongevitySession
        @Environment(\.locale) private var locale
        @Environment(\.nativeNotificationSession) private var notifications

        private var record: NativeLongevityRecord { session.model.record }

        private var calendar: Calendar {
            var calendar = locale.calendar
            calendar.locale = locale
            return calendar
        }

        var body: some View {
            Section {
                Toggle(isOn: Binding(get: { record.widget }, set: { session.setWidget($0) })) {
                    Text.shell("Show in widget")
                }
                .accessibilityIdentifier("native.longevity.widget")
                Toggle(isOn: Binding(get: { record.reminder != nil }, set: setReminder)) {
                    Text.shell("Weekly reminder")
                }
                .accessibilityIdentifier("native.longevity.reminder")
                if let schedule = record.reminder {
                    Picker(selection: weekday(schedule)) {
                        ForEach((0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }, id: \.self) { day in
                            Text(verbatim: calendar.standaloneWeekdaySymbols[day - 1]).tag(day)
                        }
                    } label: {
                        Text.shell("Day")
                    }
                    .accessibilityIdentifier("native.longevity.reminder.day")
                    DatePicker(selection: time(schedule), displayedComponents: .hourAndMinute) {
                        Text.shell("Time")
                    }
                    .accessibilityIdentifier("native.longevity.reminder.time")
                }
            } header: {
                Text.shell("Outside the app").foregroundStyle(Color.primary)
            } footer: {
                Text.shell("life.outputs.disclosure")
                    .accessibilityIdentifier("native.longevity.outputs.disclosure")
            }
        }

        private func setReminder(_ on: Bool) {
            guard on else { return session.setReminder(nil) }
            session.setReminder(.init(weekday: calendar.firstWeekday, hour: 9, minute: 0))
            Task { await notifications?.requestPermission() }
        }

        private func weekday(_ schedule: SystemSurfaceLifeTimeSource.Schedule) -> Binding<Int> {
            Binding(
                get: { schedule.weekday },
                set: { session.setReminder(.init(weekday: $0, hour: schedule.hour, minute: schedule.minute)) })
        }

        private func time(_ schedule: SystemSurfaceLifeTimeSource.Schedule) -> Binding<Date> {
            Binding(
                get: {
                    calendar.date(from: DateComponents(hour: schedule.hour, minute: schedule.minute)) ?? .now
                },
                set: {
                    let parts = calendar.dateComponents([.hour, .minute], from: $0)
                    session.setReminder(
                        .init(weekday: schedule.weekday, hour: parts.hour ?? 9, minute: parts.minute ?? 0))
                })
        }
    }
#endif
