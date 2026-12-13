#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeLongevityOutputs: View {
        let session: NativeLongevitySession
        @Environment(\.locale) private var locale
        @Environment(\.nativeNotificationSession) private var notifications

        private var record: NativeLongevityRecord { session.model.record }

        private var widget: Binding<Bool> {
            Binding(get: { record.widget }, set: { value in Task { await session.setWidget(value) } })
        }

        private var calendar: Calendar {
            var calendar = locale.calendar
            calendar.locale = locale
            return calendar
        }

        var body: some View {
            Section {
                Toggle(isOn: widget) {
                    Text.shell("Show in widget")
                }
                .accessibilityIdentifier("native.longevity.widget")
                Toggle(
                    isOn: Binding(get: { record.reminder != nil }, set: { value in Task { await setReminder(value) } })
                ) {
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
                    if notifications?.status?.authorization == .denied {
                        Text.shell("Notifications are denied in system settings.")
                            .accessibilityIdentifier("native.longevity.reminder.denied")
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            Link(destination: url) { Text.shell("Open system settings") }
                        }
                    }
                }
            } header: {
                Text.shell("Outside the app").foregroundStyle(Color.primary)
            } footer: {
                Text.shell("life.outputs.disclosure")
                    .accessibilityIdentifier("native.longevity.outputs.disclosure")
            }
            .task(id: record.reminder != nil) {
                if record.reminder != nil, notifications?.status == nil { await notifications?.load() }
            }
        }

        private func setReminder(_ enabled: Bool) async {
            guard enabled else { return await session.setReminder(nil) }
            await session.setReminder(.init(weekday: calendar.firstWeekday, hour: 9, minute: 0))
            guard record.reminder != nil else { return }
            if notifications?.status == nil { await notifications?.load() }
            await notifications?.requestPermission()
        }

        private func weekday(_ schedule: SystemSurfaceLifeTimeSource.Schedule) -> Binding<Int> {
            Binding(
                get: { schedule.weekday },
                set: { day in
                    Task {
                        await session.setReminder(.init(weekday: day, hour: schedule.hour, minute: schedule.minute))
                    }
                })
        }

        private func time(_ schedule: SystemSurfaceLifeTimeSource.Schedule) -> Binding<Date> {
            Binding(
                get: {
                    calendar.date(from: DateComponents(hour: schedule.hour, minute: schedule.minute))
                        ?? session.instant(nil)
                },
                set: {
                    let parts = calendar.dateComponents([.hour, .minute], from: $0)
                    Task {
                        await session.setReminder(
                            .init(weekday: schedule.weekday, hour: parts.hour ?? 9, minute: parts.minute ?? 0))
                    }
                })
        }
    }
#endif
