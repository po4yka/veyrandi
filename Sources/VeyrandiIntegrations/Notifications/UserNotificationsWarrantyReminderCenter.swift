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
        let russian = locale.language.languageCode?.identifier == "ru"
        let planned = requests.map { request in
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            let components = DateComponents(
                calendar: calendar, timeZone: timeZone, year: request.day.year, month: request.day.month,
                day: request.day.day, hour: UserNotificationsPurchaseReminderCenter.fireHour, minute: 0)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let content = UNMutableNotificationContent()
            content.title = russian ? "Гарантия" : "Warranty"
            content.body = Self.body(daysLeft: request.daysLeft, russian: russian)
            content.sound = .default
            return UNNotificationRequest(identifier: Self.prefix + request.id, content: content, trigger: trigger)
        }
        return await NativePendingReminders.replace(planned, for: .warranty, prefix: Self.prefix)
    }

    static func body(daysLeft: Int, russian: Bool) -> String {
        if daysLeft == 0 { return russian ? "Сегодня последний день гарантии." : "A warranty ends today." }
        return russian ? "Дней до конца гарантии: \(daysLeft)." : "Days until a warranty ends: \(daysLeft)."
    }
}
