import Foundation
import Testing
import UserNotifications
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiIntegrations

struct PurchaseReminderTextTests {
    @Test func reminderTextNamesNoPurchaseAndNoAmount() {
        #expect(UserNotificationsPurchaseReminderCenter.title(.review, russian: false) == "Purchase review")
        #expect(
            UserNotificationsPurchaseReminderCenter.body(.review, russian: false)
                == "A purchase is ready for “Was it worth it?”.")
        #expect(UserNotificationsPurchaseReminderCenter.title(.returnWindow, russian: false) == "Return window")
        #expect(
            UserNotificationsPurchaseReminderCenter.body(.returnWindow, russian: false)
                == "A return window closes in 2 days.")
        #expect(UserNotificationsPurchaseReminderCenter.title(.review, russian: true) == "Проверка покупки")
        #expect(
            UserNotificationsPurchaseReminderCenter.body(.review, russian: true)
                == "Покупка ждёт вопроса «Стоило того?».")
        #expect(UserNotificationsPurchaseReminderCenter.title(.returnWindow, russian: true) == "Срок возврата")
        #expect(
            UserNotificationsPurchaseReminderCenter.body(.returnWindow, russian: true)
                == "Срок возврата заканчивается через 2 дня.")
    }

    @Test func waitEndedNeverFiresBeforeTheEndInAnotherZone() throws {
        let end = try #require(ISO8601DateFormatter().date(from: "2026-10-22T04:00:00Z"))
        let request = NativePurchaseReminderRequest(
            id: "wait.a", day: try FinancialDate(year: 2026, month: 10, day: 22), kind: .waitEnded,
            link: .planning(spaceID: UUID()), notBefore: end)
        let zone = try #require(TimeZone(secondsFromGMT: 10 * 3600))
        let parts = try #require(UserNotificationsPurchaseReminderCenter.fire(request, timeZone: zone))
        #expect(parts.day == 23 && parts.hour == 9)
        let own = try #require(TimeZone(secondsFromGMT: 4 * 3600))
        #expect(UserNotificationsPurchaseReminderCenter.fire(request, timeZone: own)?.day == 22)
    }

    @Test func onlyGrantedPermissionSchedules() {
        #expect(UserNotificationsPurchaseReminderCenter.permits(.authorized))
        #expect(UserNotificationsPurchaseReminderCenter.permits(.provisional))
        #expect(!UserNotificationsPurchaseReminderCenter.permits(.denied))
        #expect(!UserNotificationsPurchaseReminderCenter.permits(.notDetermined))
        #if os(iOS)
            #expect(UserNotificationsPurchaseReminderCenter.permits(.ephemeral))
        #endif
    }
}
