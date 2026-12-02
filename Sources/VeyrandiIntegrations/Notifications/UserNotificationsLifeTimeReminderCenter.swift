public import Foundation
import UserNotifications
public import VeyrandiApplication
import VeyrandiCore

public protocol NativeLifeTimeReminderCenter: Sendable {
    func replace(
        _ values: SystemSurfaceLifeTime, schedule: SystemSurfaceLifeTimeSource.Schedule, locale: Locale,
        timeZone: TimeZone, now: Date) async
    func revoke() async
}

public actor UserNotificationsLifeTimeReminderCenter: NativeLifeTimeReminderCenter {
    static let base = "dev.po4yka.veyrandi.life-time."
    static let weeks = 4
    private let prefix: String

    public init(isolatedTestNamespace: UUID? = nil) {
        prefix = Self.prefix(namespace: isolatedTestNamespace)
    }

    static func prefix(namespace: UUID?) -> String {
        namespace.map { base + $0.uuidString + "." } ?? base
    }

    public func replace(
        _ values: SystemSurfaceLifeTime, schedule: SystemSurfaceLifeTimeSource.Schedule, locale: Locale,
        timeZone: TimeZone, now: Date
    ) async {
        _ = await NativeNotificationGate.shared.run {
            await self.replaceNow(values, schedule: schedule, locale: locale, timeZone: timeZone, now: now)
        }
    }

    private func replaceNow(
        _ values: SystemSurfaceLifeTime, schedule: SystemSurfaceLifeTimeSource.Schedule, locale: Locale,
        timeZone: TimeZone, now: Date
    ) async -> Bool {
        let planned = Self.requests(
            values, schedule: schedule, locale: locale, timeZone: timeZone, now: now, prefix: prefix)
        return await NativePendingReminders.replace(planned, for: .lifeTime, prefix: prefix)
    }

    public func revoke() async {
        let prefix = self.prefix
        await NativeNotificationGate.shared.run {
            let center = UNUserNotificationCenter.current()
            let pending = await center.pendingNotificationRequests().map(\.identifier)
            center.removePendingNotificationRequests(withIdentifiers: pending.filter { $0.hasPrefix(prefix) })
            let delivered = await center.deliveredNotifications().map(\.request.identifier)
            center.removeDeliveredNotifications(withIdentifiers: delivered.filter { $0.hasPrefix(prefix) })
        }
    }

    static func deliveries(
        _ schedule: SystemSurfaceLifeTimeSource.Schedule, timeZone: TimeZone, after now: Date
    ) -> [Date] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let matching = DateComponents(hour: schedule.hour, minute: schedule.minute, weekday: schedule.weekday)
        var dates: [Date] = []
        var cursor = now
        while dates.count < weeks,
            let next = calendar.nextDate(after: cursor, matching: matching, matchingPolicy: .nextTime)
        {
            dates.append(next)
            cursor = next
        }
        return dates
    }

    static func requests(
        _ values: SystemSurfaceLifeTime, schedule: SystemSurfaceLifeTimeSource.Schedule, locale: Locale,
        timeZone: TimeZone, now: Date, prefix: String
    ) -> [UNNotificationRequest] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return deliveries(schedule, timeZone: timeZone, after: now).compactMap { date in
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            guard let year = parts.year, let month = parts.month, let day = parts.day,
                let delivery = FinancialDate(checkedYear: year, month: month, day: day)
            else { return nil }
            let content = UNMutableNotificationContent()
            content.title = title(locale: locale)
            content.body = body(values, on: delivery, locale: locale, timeZone: timeZone)
            content.sound = .default
            var components = parts
            components.calendar = calendar
            components.timeZone = timeZone
            let identifier = prefix + String(format: "%04d-%02d-%02d", year, month, day)
            return UNNotificationRequest(
                identifier: identifier, content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
        }
    }

    static func title(locale: Locale) -> String {
        NativeUpcomingDueNotificationCodec.language(locale) == .russian ? "Время жизни" : "Life time"
    }

    static func body(
        _ values: SystemSurfaceLifeTime, on day: FinancialDate, locale: Locale, timeZone: TimeZone
    ) -> String {
        let russian = NativeUpcomingDueNotificationCodec.language(locale) == .russian
        let days = values.remaining(on: day).formatted(.number.locale(locale))
        let count = russian ? "Осталось дней: \u{2248}\(days)." : "Days left: \u{2248}\(days)."
        guard let total = values.total else { return count }
        let shown = time(total, locale: locale, russian: russian)
        let period = dayMonth(total.period.start, locale: locale, timeZone: timeZone) + "–"
            + dayMonth(total.period.end, locale: locale, timeZone: timeZone)
        let asOf = dayMonth(total.asOf, locale: locale, timeZone: timeZone)
        return russian
            ? "\(count) Расходы за \(period): \(shown) рабочего времени на \(asOf)."
            : "\(count) Spending for \(period): \(shown) of work time as of \(asOf)."
    }

    static func time(_ total: SystemSurfaceLifeTime.Total, locale: Locale, russian: Bool) -> String {
        let number = total.number.formatted(.number.locale(locale).precision(.fractionLength(0...1)))
        switch total.unit {
        case .minutes: return russian ? "\(number) мин" : "\(number) min"
        case .hours: return russian ? "\(number) ч" : "\(number) h"
        case .days: return russian ? "\(number) дн." : "\(number) d"
        }
    }

    static func dayMonth(_ day: FinancialDate, locale: Locale, timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let date = calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day)) ?? .distantPast
        var style = Date.FormatStyle(date: .omitted, time: .omitted, locale: locale, calendar: calendar)
        style.timeZone = timeZone
        return date.formatted(style.day().month(.abbreviated))
    }
}
