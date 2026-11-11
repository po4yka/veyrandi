#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// The Lock Screen and StandBy choice (DESIGN.md section 12). Generic is the default.
    struct NativeLockScreenOutputSettings: View {
        @Bindable var session: NativeSystemSurfaceSession

        var body: some View {
            Section {
                Picker(selection: $session.preferences.lockScreenOutput) {
                    option("Generic", detail: "Days, counts, and dates. No amounts and no names.")
                        .tag(SystemSurfaceLockScreenOutput.generic)
                    option(
                        "Names and amounts", detail: "The system can still redact them while the iPhone is locked."
                    )
                    .tag(SystemSurfaceLockScreenOutput.namesAndAmounts)
                } label: {
                    Text.shell("Lock Screen and StandBy")
                }
                .pickerStyle(.inline).labelsHidden()
                .accessibilityIdentifier("native.settings.lockScreenOutput")
            } header: {
                Text.shell("Lock Screen and StandBy").foregroundStyle(Color.primary)
            } footer: {
                Text.shell("Hidden mode and the app lock take priority over this choice.")
                    .foregroundStyle(Color("ShellSecondaryLabel", bundle: .module))
            }
        }

        private func option(_ title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text.shell(title)
                Text.shell(detail).font(.footnote)
                    .foregroundStyle(Color("ShellSecondaryLabel", bundle: .module))
            }
        }
    }

    /// Reminders for payments, renewals, and the month. They are separate from daily logging and off by default.
    /// Turning one on asks for notification permission only when the person has not answered the system request yet.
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
                    Picker(selection: $session.preferences.upcomingLeadDays) {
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
                Picker(selection: $session.preferences.upcomingHour) {
                    ForEach(SystemSurfacePreferences.hourChoices, id: \.self) { hour in
                        Text(verbatim: clock(hour)).tag(hour)
                    }
                } label: {
                    Text.shell("Time of day")
                }
                .pickerStyle(.menu).accessibilityIdentifier("native.settings.reminderHour")
                .accessibilityValue(Text(verbatim: clock(session.preferences.upcomingHour)))
                Toggle(isOn: $session.preferences.notificationAmounts) {
                    Text.shell("Show amounts in notifications")
                }
                .disabled(!sendsAmounts)
                .accessibilityIdentifier("native.settings.notificationAmounts")
            } footer: {
                Text.shell("Hidden mode and the app lock take priority.")
                    .foregroundStyle(Color("ShellSecondaryLabel", bundle: .module))
            }
            Section {
                Toggle(isOn: toggle(\.budgetWarnings)) {
                    Text.shell("Budget warnings")
                    Text.shell("When an envelope goes over")
                }
                .accessibilityIdentifier("native.settings.budgetWarnings")
                NavigationLink {
                    NativeNotificationInboxPage()
                } label: {
                    Text.shell("Inbox")
                }
                .accessibilityIdentifier("native.settings.inbox")
            }
        }

        /// Amounts can show only in a notification that names an entity.
        private var sendsAmounts: Bool {
            session.preferences.upcomingReminders || session.preferences.renewalReminders
                || session.preferences.budgetWarnings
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
                    }
                })
        }
    }
#endif
