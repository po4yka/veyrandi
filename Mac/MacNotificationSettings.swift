import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct MacNotificationSettings: View {
    let ledger: MacLedger
    let close: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var phase
    @State private var editor = NativeNotificationEditor()
    private var reminders: MacReminders { ledger.reminders }

    var body: some View {
        VStack {
            Form {
                if let session = reminders.session {
                    if let status = session.status {
                        authorization(session, status)
                        daily(session, status)
                        kinds
                    } else if !session.failed {
                        ProgressView("Notifications")
                    }
                    if session.failed || reminders.failed {
                        retry
                    }
                } else if reminders.unavailable {
                    retry
                } else {
                    ProgressView("Notifications")
                }
            }.formStyle(.grouped).scrollContentBackground(.hidden)
                .disabled(reminders.loading || reminders.session?.busy == true)
            Button("Done", action: close).keyboardShortcut(.cancelAction)
                .frame(maxWidth: .infinity, alignment: .trailing).padding()
        }
        .task { await refresh() }
        .onChange(of: phase) { _, next in
            if next == .active { Task { await refresh() } }
        }
        .onChange(of: reminders.session?.status?.preferences, initial: true) { _, value in editor.receive(value) }
    }

    private var retry: some View {
        Section {
            Text("Could not update notifications.")
            Button("Retry") {
                Task {
                    await refresh()
                    if reminders.failed { reminders.retry(ledger.read) }
                }
            }
        }
    }

    private func refresh() async {
        guard let root = ledger.store?.root else { return }
        await reminders.start(root)
        await reminders.session?.load()
    }

    private func authorization(_ session: NativeNotificationSession, _ status: NativeNotificationStatus) -> some View {
        Section("Notifications") {
            switch status.authorization {
            case .notDetermined:
                Button("Allow notifications") { Task { await session.requestPermission() } }
            case .denied:
                Text("Notifications are off in System Settings.")
            case .unknown:
                Text("Notification permission is unknown.")
            case .authorized, .provisional, .ephemeral:
                Text("Notifications are allowed.")
            }
            Button("Check again") { Task { await session.load() } }
        }
    }

    private func daily(_ session: NativeNotificationSession, _ status: NativeNotificationStatus) -> some View {
        Section("Daily logging") {
            Toggle(
                "Daily logging",
                isOn: Binding(
                    get: { status.preferences.dailyLoggingEnabled },
                    set: { apply(session, enabled: $0) }))
            DatePicker("Daily logging time", selection: $editor.time, displayedComponents: .hourAndMinute)
                .environment(\.timeZone, .gmt)
            Picker("Time zone", selection: $editor.zone) {
                ForEach(Set(TimeZone.knownTimeZoneIdentifiers + [editor.zone]).sorted(), id: \.self) { zone in
                    Text(verbatim: zone).tag(zone)
                }
            }
            Button("Save daily schedule") { apply(session, enabled: status.preferences.dailyLoggingEnabled) }
            switch status.schedule {
            case .pending(let pending):
                let time = pending.time
                let date = Date(timeIntervalSinceReferenceDate: TimeInterval(time.hour * 3600 + time.minute * 60))
                LabeledContent("Pending daily time") {
                    Text(date, format: .dateTime.hour().minute()).environment(\.timeZone, .gmt)
                }
                LabeledContent("Pending time zone", value: pending.timeZoneID)
            case .off:
                Text("Off")
            case .blocked:
                Text("Daily logging is blocked.")
            case .unknown, .needsReconciliation:
                Button("Update schedule") { Task { await session.reconcile() } }
            }
        }.disabled(!editor.initialized)
    }

    private func apply(_ session: NativeNotificationSession, enabled: Bool) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let hour = calendar.component(.hour, from: editor.time)
        let minute = calendar.component(.minute, from: editor.time)
        let language: AppLanguage = locale.language.languageCode?.identifier == "ru" ? .russian : .english
        Task {
            do {
                let time = try ReminderTimeOfDay(hour: hour, minute: minute)
                await session.apply(enabled: enabled, time: time, zone: editor.zone, language: language)
            } catch { editor.receive(session.status?.preferences) }
        }
    }

    private var kinds: some View {
        @Bindable var state = reminders
        return Section("Reminders") {
            Toggle("Upcoming payments", isOn: $state.preferences.upcomingReminders)
            Toggle("Subscription renewals", isOn: $state.preferences.renewalReminders)
            Toggle("Monthly review", isOn: $state.preferences.monthlyReview)
            Toggle("Budget warnings", isOn: $state.preferences.budgetWarnings)
            if state.preferences.upcomingReminders {
                Picker("Days before", selection: $state.preferences.upcomingLeadDays) {
                    ForEach(SystemSurfacePreferences.leadDayChoices, id: \.self) { day in Text(day, format: .number) }
                }
            }
            if state.preferences.upcomingReminders || state.preferences.renewalReminders
                || state.preferences.monthlyReview
            {
                Picker("Time", selection: $state.preferences.upcomingHour) {
                    ForEach(SystemSurfacePreferences.hourChoices, id: \.self) { hour in
                        Text(
                            Date(timeIntervalSinceReferenceDate: Double(hour * 3600)), format: .dateTime.hour().minute()
                        )
                        .environment(\.timeZone, .gmt)
                    }
                }
            }
            Text("Reminders use the open book. Notifications omit names and amounts.").foregroundStyle(.secondary)
        }
    }
}
