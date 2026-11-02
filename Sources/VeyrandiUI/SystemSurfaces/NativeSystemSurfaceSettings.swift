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

    /// Upcoming-payment reminders. They are separate from daily logging and off by default. Turning them on asks for
    /// notification permission only when the person has not answered the system request yet.
    struct NativeUpcomingReminderSettings: View {
        @Bindable var session: NativeSystemSurfaceSession
        @Environment(\.nativeNotificationSession) private var notifications

        var body: some View {
            Section {
                Toggle(isOn: .init(get: { session.preferences.upcomingReminders }, set: setReminders)) {
                    Text.shell("Upcoming payments")
                    Text.shell("Reminders the day before a planned payment.")
                }
                .accessibilityIdentifier("native.settings.upcomingReminders")
                Toggle(isOn: $session.preferences.notificationAmounts) {
                    Text.shell("Show amounts in notifications")
                }
                .disabled(!session.preferences.upcomingReminders)
                .accessibilityIdentifier("native.settings.notificationAmounts")
            } footer: {
                Text.shell("Hidden mode and the app lock take priority.")
                    .foregroundStyle(Color("ShellSecondaryLabel", bundle: .module))
            }
        }

        private func setReminders(_ enabled: Bool) {
            session.preferences.upcomingReminders = enabled
            guard enabled, let notifications else { return }
            Task {
                if notifications.status == nil { await notifications.load() }
                if notifications.status?.authorization == .notDetermined { await notifications.requestPermission() }
            }
        }
    }
#endif
