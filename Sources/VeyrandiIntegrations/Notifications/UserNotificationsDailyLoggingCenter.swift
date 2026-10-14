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
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: return .notDetermined
        case .denied: return .denied
        case .authorized: return .authorized
        case .provisional: return .provisional
        #if os(iOS)
            case .ephemeral: return .ephemeral
        #endif
        @unknown default: return .unknown
        }
    }

    public func requestAuthorization() async throws -> NativeNotificationAuthorization {
        _ = try await center.requestAuthorization(options: [.alert, .sound])
        return try await authorization()
    }

    public func replaceDailyLogging(_ schedule: NativeDailyLoggingSchedule) async throws {
        guard let zone = TimeZone(identifier: schedule.timeZoneID) else {
            throw DomainValidationError.invalidValue("daily logging time zone")
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        var components = DateComponents()
        components.calendar = calendar; components.timeZone = zone
        components.hour = schedule.time.hour; components.minute = schedule.time.minute
        let content = UNMutableNotificationContent()
        content.title = title(schedule.language); content.body = body(schedule.language)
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
        let requests = await center.pendingNotificationRequests().filter { $0.identifier == identifier }
        guard requests.count <= 1 else { throw DomainValidationError.duplicateIdentity }
        guard let request = requests.first else { return nil }
        guard let trigger = request.trigger as? UNCalendarNotificationTrigger, trigger.repeats,
            let languageCode = request.content.userInfo["language"] as? String,
            let language = AppLanguage(rawValue: languageCode), request.content.userInfo.count == 2,
            request.content.title == title(language), request.content.body == body(language),
            request.content.attachments.isEmpty, request.content.badge == nil,
            let hour = trigger.dateComponents.hour, let minute = trigger.dateComponents.minute,
            let zone = request.content.userInfo["zone"] as? String,
            let expectedZone = TimeZone(identifier: zone), trigger.dateComponents.timeZone == expectedZone,
            trigger.dateComponents.year == nil, trigger.dateComponents.month == nil,
            trigger.dateComponents.day == nil, trigger.dateComponents.weekday == nil
        else { throw DomainValidationError.invalidState("unexpected daily logging request") }
        return try .init(time: .init(hour: hour, minute: minute), timeZoneID: zone, language: language)
    }

    private func title(_ language: AppLanguage) -> String {
        switch language {
        case .english: "Daily logging"
        case .russian: "Записи за день"
        }
    }
    private func body(_ language: AppLanguage) -> String {
        switch language {
        case .english: "Open Veyrandi to review today's records."
        case .russian: "Откройте Veyrandi, чтобы проверить сегодняшние записи."
        }
    }
}
