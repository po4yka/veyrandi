import UserNotifications
import VeyrandiApplication

/// The system calls of a center that adds one request at a time, so a test can record them without the OS center.
protocol NativeNotificationSystem: Sendable {
    func authorization() async throws -> NativeNotificationAuthorization
    func add(_ request: UNNotificationRequest) async throws
}

struct UserNotificationsSystem: NativeNotificationSystem {
    func authorization() async throws -> NativeNotificationAuthorization {
        try await NativeNotificationRead.value { reply in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                reply(NativeDailyLoggingNotificationCodec.authorization(settings))
            }
        }
    }

    func add(_ request: UNNotificationRequest) async throws {
        try await UNUserNotificationCenter.current().add(request)
    }
}
