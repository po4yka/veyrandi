import Foundation
import UserNotifications
import VeyrandiApplication
import VeyrandiCore

/// Decode SDK values inside their callback; only immutable application values cross the read boundary.
enum NativeDailyLoggingNotificationCodec {
    static func authorization(_ settings: UNNotificationSettings) -> NativeNotificationAuthorization {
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

    static func pending(_ requests: [UNNotificationRequest], identifier: String) throws -> NativeDailyLoggingSchedule? {
        let requests = requests.filter { $0.identifier == identifier }
        guard requests.count <= 1 else { throw DomainValidationError.duplicateIdentity }
        guard let request = requests.first else { return nil }
        guard let trigger = request.trigger as? UNCalendarNotificationTrigger, trigger.repeats,
            let languageCode = request.content.userInfo["language"] as? String,
            let language = AppLanguage(rawValue: languageCode), request.content.userInfo.count == 2,
            request.content.title == title(language), request.content.body == body(language),
            request.content.attachments.isEmpty, request.content.badge == nil,
            let hour = trigger.dateComponents.hour, let minute = trigger.dateComponents.minute,
            let zone = request.content.userInfo["zone"] as? String,
            let expectedZone = DomainTimeZone.zone(for: zone), trigger.dateComponents.timeZone == expectedZone,
            trigger.dateComponents.year == nil, trigger.dateComponents.month == nil,
            trigger.dateComponents.day == nil, trigger.dateComponents.weekday == nil
        else { throw DomainValidationError.invalidState("unexpected daily logging request") }
        return try .init(time: .init(hour: hour, minute: minute), timeZoneID: zone, language: language)
    }

    static func title(_ language: AppLanguage) -> String {
        switch language {
        case .english: "Daily logging"
        case .russian: "Записи за день"
        }
    }
    static func body(_ language: AppLanguage) -> String {
        switch language {
        case .english: "Open Veyrandi to review today's records."
        case .russian: "Откройте Veyrandi, чтобы проверить сегодняшние записи."
        }
    }
}
