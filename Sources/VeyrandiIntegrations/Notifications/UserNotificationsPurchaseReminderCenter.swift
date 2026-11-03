public import Foundation
import UserNotifications
public import VeyrandiApplication
import VeyrandiCore

/// Schedules the purchase review and return-window reminders at 09:00 local time (F-263, F-066). It owns only the
/// requests with its own prefix. The text names no purchase and no amount, so a locked device shows nothing private.
/// A pending request is not delivery evidence.
public actor UserNotificationsPurchaseReminderCenter: NativePurchaseReminderScheduler {
    static let prefix = "dev.po4yka.veyrandi.purchase."
    static let fireHour = 9
    private let center = UNUserNotificationCenter.current()
    private let locale: Locale
    private let timeZone: TimeZone

    public init(locale: Locale, timeZone: TimeZone = .current) {
        self.locale = locale
        self.timeZone = timeZone
    }

    @discardableResult
    public func replace(_ requests: [NativePurchaseReminderRequest]) async -> Bool {
        await removeOwned()
        let settings = await center.notificationSettings()
        guard Self.permits(settings.authorizationStatus) else { return false }
        let russian = locale.language.languageCode?.identifier == "ru"
        for request in requests {
            let content = UNMutableNotificationContent()
            content.title = Self.title(request.kind, russian: russian)
            content.body = Self.body(request.kind, russian: russian)
            content.sound = .default
            var components = DateComponents(
                calendar: Calendar(identifier: .gregorian), timeZone: timeZone, year: request.day.year,
                month: request.day.month, day: request.day.day, hour: Self.fireHour, minute: 0)
            components.calendar?.timeZone = timeZone
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            guard trigger.nextTriggerDate() != nil else { continue }
            let notification = UNNotificationRequest(
                identifier: Self.prefix + request.id, content: content, trigger: trigger)
            try? await center.add(notification)
        }
        return true
    }

    static func permits(_ status: UNAuthorizationStatus) -> Bool {
        #if os(iOS)
            if status == .ephemeral { return true }
        #endif
        return status == .authorized || status == .provisional
    }

    private func removeOwned() async {
        let owned = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(Self.prefix) }
        center.removePendingNotificationRequests(withIdentifiers: owned)
    }

    static func title(_ kind: NativePurchaseReminderRequest.Kind, russian: Bool) -> String {
        switch (kind, russian) {
        case (.review, false): "Purchase review"
        case (.review, true): "Проверка покупки"
        case (.returnWindow, false): "Return window"
        case (.returnWindow, true): "Срок возврата"
        }
    }

    static func body(_ kind: NativePurchaseReminderRequest.Kind, russian: Bool) -> String {
        switch (kind, russian) {
        case (.review, false): "A purchase is ready for “Was it worth it?”."
        case (.review, true): "Покупка ждёт вопроса «Стоило того?»."
        case (.returnWindow, false): "A return window closes in 2 days."
        case (.returnWindow, true): "Срок возврата заканчивается через 2 дня."
        }
    }
}
