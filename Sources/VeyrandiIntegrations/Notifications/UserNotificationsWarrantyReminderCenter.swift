public import Foundation
import UserNotifications
public import VeyrandiApplication
import VeyrandiCore

public actor UserNotificationsWarrantyReminderCenter: NativeWarrantyReminderScheduler {
    static let prefix = "dev.po4yka.veyrandi.warranty."
    private let center = UNUserNotificationCenter.current()
    private let locale: Locale
    private let timeZone: TimeZone

    public init(locale: Locale, timeZone: TimeZone = .current) {
        self.locale = locale
        self.timeZone = timeZone
    }

    public func requestPermission() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            NativeFailureLog.record("warranty reminder authorization", error)
            return false
        }
    }

    private var last: Task<Bool, Never>?

    @discardableResult
    public func replace(_ requests: [NativeWarrantyReminderRequest]) async -> Bool {
        let previous = last
        let task = Task {
            _ = await previous?.value
            return await NativeNotificationGate.shared.run { await self.replaceNow(requests) }
        }
        last = task
        return await task.value
    }

    private func replaceNow(_ requests: [NativeWarrantyReminderRequest]) async -> Bool {
        let owned = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(Self.prefix) }
        center.removePendingNotificationRequests(withIdentifiers: owned)
        let settings = await center.notificationSettings()
        guard UserNotificationsPurchaseReminderCenter.permits(settings.authorizationStatus) else { return false }
        let russian = locale.language.languageCode?.identifier == "ru"
        let planned: [(request: NativeWarrantyReminderRequest, trigger: UNCalendarNotificationTrigger, date: Date)] =
            requests.compactMap { request in
                var components = DateComponents(
                    calendar: Calendar(identifier: .gregorian), timeZone: timeZone, year: request.day.year,
                    month: request.day.month, day: request.day.day,
                    hour: UserNotificationsPurchaseReminderCenter.fireHour,
                    minute: 0)
                components.calendar?.timeZone = timeZone
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                return trigger.nextTriggerDate().map { (request, trigger, $0) }
            }
        let pending = await NativeNotificationBudget.pending()
        for (request, trigger, _) in NativeNotificationBudget.kept(
            planned, for: .warranty, pending: pending, fireDate: \.date)
        {
            let content = UNMutableNotificationContent()
            content.title = russian ? "Гарантия" : "Warranty"
            content.body = Self.body(daysLeft: request.daysLeft, russian: russian)
            content.sound = .default
            do {
                try await center.add(
                    UNNotificationRequest(identifier: Self.prefix + request.id, content: content, trigger: trigger))
            } catch {
                NativeFailureLog.record("warranty reminder add", error)
            }
        }
        return true
    }

    static func body(daysLeft: Int, russian: Bool) -> String {
        if daysLeft == 0 { return russian ? "Сегодня последний день гарантии." : "A warranty ends today." }
        return russian ? "Дней до конца гарантии: \(daysLeft)." : "Days until a warranty ends: \(daysLeft)."
    }
}
