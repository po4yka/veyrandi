import Testing
import UserNotifications
import VeyrandiApplication

@testable import VeyrandiIntegrations

/// The reminder text shows on a locked device, so it names no purchase, payee, or amount.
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
