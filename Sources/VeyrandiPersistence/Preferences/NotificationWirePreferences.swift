import VeyrandiApplication
import VeyrandiCore

struct NotificationWirePreferences: Codable {
    let format: String
    let enabled: Bool
    let hour: Int
    let minute: Int
    let zone: String
    let language: String
    let revision: UInt64

    init(_ value: NativeNotificationPreferences) {
        format = "veyrandi-daily-logging"
        enabled = value.dailyLoggingEnabled; hour = value.time.hour; minute = value.time.minute
        zone = value.timeZoneID; language = value.language.rawValue; revision = value.revision.rawValue
    }

    func value() throws -> NativeNotificationPreferences {
        guard format == "veyrandi-daily-logging", let language = AppLanguage(rawValue: language) else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            dailyLoggingEnabled: enabled, time: .init(hour: hour, minute: minute), timeZoneID: zone,
            language: language, revision: .init(revision))
    }
}
