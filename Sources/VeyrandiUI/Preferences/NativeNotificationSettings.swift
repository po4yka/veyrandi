#if os(iOS)
    import Foundation
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeNotificationSettings: View {
        @Environment(\.nativeNotificationSession) private var session
        @Environment(\.locale) private var locale
        @State private var editor = NativeNotificationEditor()

        var body: some View {
            Section {
                if let session, let status = session.status {
                    controls(session, status: status)
                    Text.shell(LocalizedStringKey(status.authorization.labelKey))
                        .accessibilityIdentifier("native.settings.notificationAuthorization")
                    Text.shell(LocalizedStringKey(status.schedule.labelKey))
                        .accessibilityIdentifier("native.settings.notificationSchedule")
                    if case .pending(let schedule) = status.schedule { pending(schedule) }
                    Button {
                        Task { await session.requestPermission() }
                    } label: {
                        Text.shell("Allow notifications")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.settings.notificationPermission")
                    Button {
                        Task { await session.reconcile() }
                    } label: {
                        Text.shell("Recheck daily schedule")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.settings.notificationReconcile")
                    if status.authorization == .denied {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            Link(destination: url) { Text.shell("Open system settings") }
                                .buttonStyle(.actionCapsule)
                        }
                    }
                    if session.failed { Text.shell("Notification settings were not saved. Try again.") }
                } else if let session, !session.failed {
                    ProgressView { Text.shell("Notifications") }
                } else {
                    Text.shell("Notification settings could not be opened.")
                    Button {
                        Task { await session?.load() }
                    } label: {
                        Text.shell("Check again")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.settings.notificationRetry")
                }
            } header: {
                Text.shell("Notifications").foregroundStyle(Color.primary)
            } footer: {
                Text.shell("Daily logging uses generic text on this device. A pending request does not mean delivery.")
                    .foregroundStyle(Color("ShellSecondaryLabel", bundle: VeyrandiTypography.localizationBundle))
            }
            .disabled(session?.busy == true)
            .task {
                if session?.status == nil { await session?.load() }
            }
            .onChange(of: session?.status?.preferences, initial: true) {
                editor.receive(session?.status?.preferences)
            }
        }

        private func controls(_ session: NativeNotificationSession, status: NativeNotificationStatus) -> some View {
            Group {
                Toggle(
                    isOn: .init(get: { status.preferences.dailyLoggingEnabled }, set: { apply(session, enabled: $0) })
                ) {
                    Text.shell("Daily logging")
                }
                .accessibilityIdentifier("native.settings.dailyLogging")
                DatePicker(selection: $editor.time, displayedComponents: .hourAndMinute) {
                    Text.shell("Daily logging time")
                }
                .environment(\.timeZone, .gmt)
                .accessibilityIdentifier("native.settings.dailyLoggingTime")
                NativeTimeZoneLink(zone: $editor.zone)
                    .accessibilityIdentifier("native.settings.dailyLoggingZone")
                Button {
                    apply(session, enabled: status.preferences.dailyLoggingEnabled)
                } label: {
                    Text.shell("Save daily schedule")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.settings.saveDailyLogging")
            }
            .disabled(!editor.initialized)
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
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            let fields = calendar.dateComponents([.hour, .minute], from: editor.time)
            guard let hour = fields.hour, let minute = fields.minute else { return }
            let value: ReminderTimeOfDay
            do {
                value = try ReminderTimeOfDay(hour: hour, minute: minute)
            } catch {
                NativeFailureLog.record("notification time", error)
                return
            }
            let language: AppLanguage = locale.language.languageCode?.identifier == "ru" ? .russian : .english
            Task { await session.apply(enabled: enabled, time: value, zone: editor.zone, language: language) }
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
        var labelKey: String {
            switch self {
            case .off: "Daily logging is off."
            case .pending: "Daily logging is pending on this device."
            case .blocked: "Daily logging is blocked by system permission."
            case .needsReconciliation: "The saved daily schedule needs reconciliation."
            case .unknown: "The original daily schedule outcome is unknown. Recheck it."
            }
        }
    }
#endif
