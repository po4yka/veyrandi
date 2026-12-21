#if os(iOS)
    import Foundation
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeNotificationSettings: View {
        @Environment(\.nativeNotificationSession) private var session
        @Environment(\.locale) private var locale
        @State private var editor = NativeNotificationEditor()

        var body: some View {
            Section {
                if let session, let status = session.status {
                    controls(session, status: status)
                    Text.shell(LocalizedStringKey(status.authorization.labelKey))
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.settings.notificationAuthorization")
                    if let schedule = status.schedule.labelKey {
                        Text.shell(LocalizedStringKey(schedule))
                            .accessibilityIdentifier("native.settings.notificationSchedule")
                    }
                    if case .pending(let schedule) = status.schedule { pending(schedule) }
                    actions(session, status: status)
                    if session.failed { Text.shell("Notification settings were not saved. Try again.") }
                } else if let session, !session.failed {
                    ProgressView { Text.shell("Notifications") }
                } else {
                    Text.shell("Notification settings could not be opened.")
                    if let session {
                        Button {
                            Task { await session.load() }
                        } label: {
                            Text.shell("Check again")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.settings.notificationRetry")
                    }
                }
            } footer: {
                if session?.status?.preferences.dailyLoggingEnabled == true {
                    Text.shell(
                        "Daily logging uses generic text on this device. A pending request does not mean delivery."
                    )
                    .foregroundStyle(Lumen.secondaryInk)
                }
            }
            .disabled(session?.busy == true)
            .task {
                if let session, !session.failed { await session.load() }
            }
            .onChange(of: session?.status?.preferences, initial: true) {
                editor.receive(session?.status?.preferences, following: session?.busy != true)
            }
            .onChange(of: session?.busy) {
                editor.receive(session?.status?.preferences, following: session?.busy != true)
            }
            .onChange(of: editor.time) { applyEdit() }
            .onChange(of: editor.zone) { applyEdit() }
        }

        @ViewBuilder private func actions(_ session: NativeNotificationSession, status: NativeNotificationStatus)
            -> some View
        {
            let request = status.authorization == .notDetermined
            if status.authorization != .denied {
                Button {
                    Task {
                        if request { await session.requestPermission() } else { await session.load() }
                    }
                } label: {
                    Text.shell(request ? "Allow notifications" : "Check permission")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.settings.notificationPermission")
            }
            if status.schedule != .off {
                Button {
                    Task { await session.reconcile() }
                } label: {
                    Text.shell("Recheck daily schedule")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.settings.notificationReconcile")
            }
            if status.authorization == .denied {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    Link(destination: url) { Text.shell("Open system settings") }
                        .buttonStyle(.actionCapsule)
                }
            }
        }

        private func controls(_ session: NativeNotificationSession, status: NativeNotificationStatus) -> some View {
            Group {
                Toggle(
                    isOn: .init(get: { enabled(session, status) }, set: { apply(session, enabled: $0) })
                ) {
                    Text.shell("Daily logging")
                }
                .accessibilityIdentifier("native.settings.dailyLogging")
                if status.preferences.dailyLoggingEnabled {
                    schedule(session, status: status)
                } else {
                    DisclosureGroup {
                        schedule(session, status: status)
                    } label: {
                        Text.shell("Daily schedule")
                    }
                }
            }
            .disabled(!editor.initialized)
        }

        @ViewBuilder private func schedule(_ session: NativeNotificationSession, status: NativeNotificationStatus)
            -> some View
        {
            DatePicker(selection: $editor.time, displayedComponents: .hourAndMinute) {
                Text.shell("Daily logging time")
            }
            .environment(\.timeZone, .gmt)
            .accessibilityIdentifier("native.settings.dailyLoggingTime")
            NativeTimeZoneLink(zone: $editor.zone)
                .accessibilityIdentifier("native.settings.dailyLoggingZone")
        }

        private func applyEdit() {
            guard editor.initialized, editor.changed, let session, session.status != nil else { return }
            let time = editor.timeChanged ? reminderTime() : nil
            let zone = editor.zoneChanged ? editor.zone : nil
            editor.markSent()
            Task { await session.apply(time: time, zone: zone, language: language) }
        }

        private func enabled(_ session: NativeNotificationSession, _ status: NativeNotificationStatus) -> Bool {
            session.requestedEnabled ?? status.preferences.dailyLoggingEnabled
        }

        private func pending(_ schedule: NativeDailyLoggingSchedule) -> some View {
            Group {
                LabeledContent {
                    Text(clock(schedule.time), format: .dateTime.hour().minute())
                        .environment(\.timeZone, .gmt)
                        .accessibilityIdentifier("native.settings.pendingDailyTime").foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Pending daily time")
                }
                LabeledContent {
                    NativeTimeZoneText(identifier: schedule.timeZoneID, locale: locale)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("native.settings.pendingDailyZone")
                } label: {
                    Text.shell("Pending time zone")
                }
            }
        }

        private func clock(_ time: ReminderTimeOfDay) -> Date {
            Date(timeIntervalSinceReferenceDate: TimeInterval(time.hour * 3600 + time.minute * 60))
        }

        private func apply(_ session: NativeNotificationSession, enabled: Bool) {
            Task { await session.apply(enabled: enabled, language: language) }
        }

        private var language: AppLanguage {
            locale.language.languageCode?.identifier == "ru" ? .russian : .english
        }

        private func reminderTime() -> ReminderTimeOfDay? {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            let fields = calendar.dateComponents([.hour, .minute], from: editor.time)
            guard let hour = fields.hour, let minute = fields.minute else { return nil }
            do { return try ReminderTimeOfDay(hour: hour, minute: minute) } catch { return nil }
        }
    }

    private extension NativeNotificationAuthorization {
        var labelKey: String {
            switch self {
            case .notDetermined: "Notification permission has not been requested."
            case .denied: "Notifications are denied in system settings."
            case .authorized: "Notification permission is allowed."
            case .provisional: "Quiet notifications are allowed."
            case .ephemeral: "Notification permission is temporary."
            case .unknown: "Notification permission is unknown."
            }
        }
    }
    private extension NativeNotificationScheduleState {
        var labelKey: String? {
            switch self {
            case .off: nil
            case .pending: "Daily logging is pending on this device."
            case .blocked: "Daily logging is blocked by system permission."
            case .needsReconciliation: "The saved daily schedule needs reconciliation."
            case .unknown: "The original daily schedule outcome is unknown. Recheck it."
            }
        }
    }
#endif
