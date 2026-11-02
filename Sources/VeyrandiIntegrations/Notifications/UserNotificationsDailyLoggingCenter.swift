public import Foundation
import UserNotifications
public import VeyrandiApplication
import VeyrandiCore

/// Real local OS scheduling. An accepted pending request is not delivery evidence.
public actor UserNotificationsDailyLoggingCenter: NativeNotificationCenter {
    private let center = UNUserNotificationCenter.current()
    private let identifier: String

    public init(isolatedTestNamespace: UUID? = nil) {
        let base = "dev.po4yka.veyrandi.daily-logging"
        identifier = isolatedTestNamespace.map { base + "." + $0.uuidString } ?? base
    }

    public func authorization() async throws -> NativeNotificationAuthorization {
        try await NativeNotificationRead.value { reply in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                reply(NativeDailyLoggingNotificationCodec.authorization(settings))
            }
        }
    }

    public func requestAuthorization() async throws -> NativeNotificationAuthorization {
        _ = try await center.requestAuthorization(options: [.alert, .sound])
        return try await authorization()
    }

    public func replaceDailyLogging(_ schedule: NativeDailyLoggingSchedule) async throws {
        guard let zone = DomainTimeZone.zone(for: schedule.timeZoneID) else {
            throw DomainValidationError.invalidValue("daily logging time zone")
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        var components = DateComponents()
        components.calendar = calendar; components.timeZone = zone
        components.hour = schedule.time.hour; components.minute = schedule.time.minute
        let content = UNMutableNotificationContent()
        content.title = NativeDailyLoggingNotificationCodec.title(schedule.language)
        content.body = NativeDailyLoggingNotificationCodec.body(schedule.language)
        content.sound = .default
        content.userInfo = ["language": schedule.language.rawValue, "zone": schedule.timeZoneID]
        let request = UNNotificationRequest(
            identifier: identifier, content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true))
        try Task.checkCancellation()
        try await center.add(request)
    }

    public func removeDailyLogging() async throws {
        try Task.checkCancellation()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    public func pendingDailyLogging() async throws -> NativeDailyLoggingSchedule? {
        let identifier = self.identifier
        let result: Result<NativeDailyLoggingSchedule?, any Error> = try await NativeNotificationRead.value { reply in
            UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
                reply(Result { try NativeDailyLoggingNotificationCodec.pending(requests, identifier: identifier) })
            }
        }
        return try result.get()
    }
}
