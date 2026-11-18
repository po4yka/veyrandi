public import VeyrandiCore

/// Person-owned daily logging settings. They grant no financial or source authority.
public struct NativeNotificationPreferences: Hashable, Sendable {
    public let dailyLoggingEnabled: Bool
    public let language: AppLanguage
    public let time: ReminderTimeOfDay
    public let timeZoneID: String
    public let revision: Revision

    public init(
        dailyLoggingEnabled: Bool, time: ReminderTimeOfDay, timeZoneID: String, language: AppLanguage = .english,
        revision: Revision = .initial
    ) throws {
        _ = try CalendarPreferences(timeZoneID: timeZoneID)
        self.dailyLoggingEnabled = dailyLoggingEnabled
        self.language = language
        self.time = time
        self.timeZoneID = timeZoneID
        self.revision = revision
    }

    /// The reminder before the person saves one. The store passes the time zone of the device; `UTC` is for
    /// synthetic values only.
    public static func fresh(timeZoneID: String = "UTC") throws -> Self {
        try .init(dailyLoggingEnabled: false, time: .init(hour: 20, minute: 0), timeZoneID: timeZoneID)
    }
}

public protocol NativeNotificationStore: Sendable {
    func read() async throws -> NativeNotificationPreferences
    func save(_ value: NativeNotificationPreferences, expectedRevision: Revision) async throws
        -> NativeNotificationPreferences
}

public enum NativeNotificationAuthorization: String, Hashable, Sendable {
    case notDetermined, denied, authorized, provisional, ephemeral, unknown
    public var permitsScheduling: Bool { self == .authorized || self == .provisional || self == .ephemeral }
}

public struct NativeDailyLoggingSchedule: Hashable, Sendable {
    public let language: AppLanguage
    public let time: ReminderTimeOfDay
    public let timeZoneID: String
    public init(time: ReminderTimeOfDay, timeZoneID: String, language: AppLanguage = .english) throws {
        _ = try CalendarPreferences(timeZoneID: timeZoneID)
        self.language = language
        self.time = time
        self.timeZoneID = timeZoneID
    }
}

public protocol NativeNotificationCenter: Sendable {
    func authorization() async throws -> NativeNotificationAuthorization
    func requestAuthorization() async throws -> NativeNotificationAuthorization
    func replaceDailyLogging(_ schedule: NativeDailyLoggingSchedule) async throws
    func removeDailyLogging() async throws
    func pendingDailyLogging() async throws -> NativeDailyLoggingSchedule?
}

public enum NativeNotificationScheduleState: Hashable, Sendable {
    case off, pending(NativeDailyLoggingSchedule), blocked, needsReconciliation, unknown
}

public struct NativeNotificationStatus: Hashable, Sendable {
    public let preferences: NativeNotificationPreferences
    public let authorization: NativeNotificationAuthorization
    public let schedule: NativeNotificationScheduleState
    public init(
        preferences: NativeNotificationPreferences, authorization: NativeNotificationAuthorization,
        schedule: NativeNotificationScheduleState
    ) {
        self.preferences = preferences
        self.authorization = authorization
        self.schedule = schedule
    }
}
