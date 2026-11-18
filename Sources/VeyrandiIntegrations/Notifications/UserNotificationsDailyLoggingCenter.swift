public import Foundation
import UserNotifications
public import VeyrandiApplication
import VeyrandiCore

/// Real local OS scheduling. An accepted pending request is not delivery evidence.
public actor UserNotificationsDailyLoggingCenter: NativeNotificationCenter {
    private var center: UNUserNotificationCenter { .current() }
    private let identifier: String
    private let system: any NativeNotificationSystem

    public init(isolatedTestNamespace: UUID? = nil) {
        identifier = Self.identifier(isolatedTestNamespace)
        system = UserNotificationsSystem()
    }

    init(namespace: UUID?, system: any NativeNotificationSystem) {
        identifier = Self.identifier(namespace)
        self.system = system
    }

    static func identifier(_ namespace: UUID?) -> String {
        let base = "dev.po4yka.veyrandi.daily-logging"
        return namespace.map { base + "." + $0.uuidString } ?? base
    }

    public func authorization() async throws -> NativeNotificationAuthorization { try await system.authorization() }

    public func requestAuthorization() async throws -> NativeNotificationAuthorization {
        _ = try await center.requestAuthorization(options: [.alert, .sound])
        return try await authorization()
    }

    /// One request with the identifier of the center replaces the pending one, so the reminder never doubles.
    public func replaceDailyLogging(_ schedule: NativeDailyLoggingSchedule) async throws {
        let request = try Self.request(schedule, identifier: identifier)
        try Task.checkCancellation()
        try await system.add(request)
    }

    /// The repeating request of a schedule: the hour and minute in the zone of the schedule, on every day.
    static func request(_ schedule: NativeDailyLoggingSchedule, identifier: String) throws -> UNNotificationRequest {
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
        return UNNotificationRequest(
            identifier: identifier, content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true))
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
