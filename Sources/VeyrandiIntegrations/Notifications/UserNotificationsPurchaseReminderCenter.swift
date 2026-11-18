public import Foundation
import UserNotifications
public import VeyrandiApplication
import VeyrandiCore

/// Schedules the purchase review and return-window reminders at 09:00 local time (F-263, F-066). It owns only the
/// requests with its own prefix. The text names no purchase and no amount, so a locked device shows nothing private.
/// A pending request is not delivery evidence.
public actor UserNotificationsPurchaseReminderCenter: NativePurchaseReminderScheduler {
    static let prefix = "dev.po4yka.veyrandi.purchase."
    static let fireHour = NativePurchaseReminders.fireHour
    private let center = UNUserNotificationCenter.current()
    private let locale: Locale
    private let timeZone: TimeZone

    public init(locale: Locale, timeZone: TimeZone = .current) {
        self.locale = locale
        self.timeZone = timeZone
    }

    private var last: Task<Bool, Never>?

    /// Calls run one after another: two replacements that interleave across their waits could leave a stale request.
    @discardableResult
    public func replace(_ requests: [NativePurchaseReminderRequest]) async -> Bool {
        let previous = last
        let task = Task {
            _ = await previous?.value
            return await NativeNotificationGate.shared.run { await self.replaceNow(requests) }
        }
        last = task
        return await task.value
    }

    private func replaceNow(_ requests: [NativePurchaseReminderRequest]) async -> Bool {
        await removeOwned()
        let settings = await center.notificationSettings()
        guard Self.permits(settings.authorizationStatus) else { return false }
        let russian = locale.language.languageCode?.identifier == "ru"
        let planned: [(request: NativePurchaseReminderRequest, trigger: UNCalendarNotificationTrigger, date: Date)] =
            requests.compactMap { request in
                guard let components = Self.fire(request, timeZone: timeZone) else { return nil }
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                return trigger.nextTriggerDate().map { (request, trigger, $0) }
            }
        let pending = await NativeNotificationBudget.pending()
        for (request, trigger, _) in NativeNotificationBudget.kept(
            planned, for: .purchase, pending: pending, fireDate: \.date)
        {
            let content = UNMutableNotificationContent()
            content.title = Self.title(request.kind, russian: russian)
            content.body = Self.body(request.kind, russian: russian)
            content.sound = .default
            content.userInfo = ["link": request.link.url.absoluteString]
            let notification = UNNotificationRequest(
                identifier: Self.prefix + request.id, content: content, trigger: trigger)
            try? await center.add(notification)
        }
        return true
    }

    /// The fire hour on the request day in `timeZone`. A request with `notBefore` that this falls before moves day
    /// by day until it is at or after that instant, so a wait-ended notice never comes before the end.
    static func fire(_ request: NativePurchaseReminderRequest, timeZone: TimeZone) -> DateComponents? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        var parts = DateComponents(
            year: request.day.year, month: request.day.month, day: request.day.day, hour: fireHour)
        guard var date = calendar.date(from: parts) else { return nil }
        if let notBefore = request.notBefore {
            for _ in 0..<3 where date < notBefore {
                guard let next = calendar.date(byAdding: .day, value: 1, to: date) else { return nil }
                date = next
            }
            guard date >= notBefore else { return nil }
        }
        parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        parts.calendar = calendar
        parts.timeZone = timeZone
        return parts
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
        case (.waitEnded, false): "Wait ended"
        case (.waitEnded, true): "Ожидание закончилось"
        }
    }

    static func body(_ kind: NativePurchaseReminderRequest.Kind, russian: Bool) -> String {
        switch (kind, russian) {
        case (.review, false): "A purchase is ready for “Was it worth it?”."
        case (.review, true): "Покупка ждёт вопроса «Стоило того?»."
        case (.returnWindow, false): "A return window closes in 2 days."
        case (.returnWindow, true): "Срок возврата заканчивается через 2 дня."
        case (.waitEnded, false): "A purchase is ready to decide."
        case (.waitEnded, true): "Покупка готова к решению."
        }
    }
}
