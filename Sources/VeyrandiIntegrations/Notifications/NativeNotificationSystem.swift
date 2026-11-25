import UserNotifications
import VeyrandiApplication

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
