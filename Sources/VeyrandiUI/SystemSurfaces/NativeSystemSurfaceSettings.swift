#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeUpcomingReminderSettings: View {
        @Bindable var session: NativeSystemSurfaceSession
        @Environment(\.nativeNotificationSession) private var notifications
        @Environment(\.locale) private var locale

        var body: some View {
            Section {
                Toggle(isOn: toggle(\.upcomingReminders)) {
                    Text.shell("Upcoming payments")
                }
                .accessibilityIdentifier("native.settings.upcomingReminders")
                if session.preferences.upcomingReminders {
                    LumenPicker(selection: $session.preferences.upcomingLeadDays) {
                        ForEach(SystemSurfacePreferences.leadDayChoices, id: \.self) { days in
                            lead(days).tag(days)
                        }
                    } label: {
                        Text.shell("Lead time")
                    }
                    .pickerStyle(.menu).accessibilityIdentifier("native.settings.reminderLead")
                    .accessibilityValue(lead(session.preferences.upcomingLeadDays))
                }
                Toggle(isOn: toggle(\.renewalReminders)) {
                    Text.shell("Renewals")
                    Text.shell("Three days before")
                }
                .accessibilityIdentifier("native.settings.renewalReminders")
                Toggle(isOn: toggle(\.monthlyReview)) {
                    Text.shell("Monthly review")
                    Text.shell("On the first day of the month")
                }
                .accessibilityIdentifier("native.settings.monthlyReview")
                LumenPicker(selection: $session.preferences.upcomingHour) {
                    ForEach(SystemSurfacePreferences.hourChoices, id: \.self) { hour in
                        Text(verbatim: clock(hour)).tag(hour)
                    }
                } label: {
                    Text.shell("Time of day")
                }
                .pickerStyle(.menu).accessibilityIdentifier("native.settings.reminderHour")
                .accessibilityValue(Text(verbatim: clock(session.preferences.upcomingHour)))
            } footer: {
                if notifications?.status?.authorization == .denied {
                    Text.shell("Notifications are off in system settings, so these reminders cannot arrive.")
                        .accessibilityIdentifier("native.settings.remindersDenied")
                }
            }
            Section {
                Toggle(isOn: toggle(\.budgetWarnings)) {
                    Text.shell("Budget warnings")
                    Text.shell("When an envelope goes over")
                }
                .accessibilityIdentifier("native.settings.budgetWarnings")
                Toggle(isOn: $session.preferences.tripLiveActivity) {
                    Text.shell("Trip on Lock Screen")
                    Text.shell("The day of a trip in progress")
                }
                .accessibilityIdentifier("native.settings.tripLiveActivity")
                NavigationLink {
                    NativeNotificationInboxPage()
                } label: {
                    Text.shell("Inbox")
                }
                .accessibilityIdentifier("native.settings.inbox")
            }
        }

        private func lead(_ days: Int) -> Text {
            switch days {
            case 1: Text.shell("1 day before")
            case 2: Text.shell("2 days before")
            default: Text.shell("3 days before")
            }
        }

        private func clock(_ hour: Int) -> String {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            let date = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: hour)) ?? .distantPast
            return date.formatted(
                Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, calendar: calendar, timeZone: .gmt))
        }

        private func toggle(_ path: WritableKeyPath<SystemSurfacePreferences, Bool>) -> Binding<Bool> {
            .init(
                get: { session.preferences[keyPath: path] },
                set: { enabled in
                    session.preferences[keyPath: path] = enabled
                    guard enabled, let notifications else { return }
                    Task {
                        if notifications.status == nil { await notifications.load() }
                        if notifications.status?.authorization == .notDetermined {
                            await notifications.requestPermission()
                        }
                        if notifications.status?.authorization == .denied {
                            session.preferences[keyPath: path] = false
                        }
                    }
                })
        }
    }

    struct NativeSearchNamesSettings: View {
        @Bindable var session: NativeSystemSurfaceSession

        var body: some View {
            Section {
                Toggle(isOn: $session.preferences.searchNames) {
                    Text.shell("Show names in Search")
                }
                .accessibilityIdentifier("native.settings.searchNames")
            } footer: {
                Text.shell(
                    "Account and goal names, with no amounts. Not shown while “Require authentication” is on.")
            }
        }
    }
#endif
