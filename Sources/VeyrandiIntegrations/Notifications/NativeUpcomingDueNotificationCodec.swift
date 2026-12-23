import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeUpcomingDueNotificationCodec {
    static let base = "dev.po4yka.veyrandi.upcoming-due."

    static func title(_ disclosure: SystemSurfaceDueReminder.Disclosure, locale: Locale, leadDays: Int = 1) -> String {
        let text = NativeNotificationText(locale: locale)
        switch disclosure {
        case .monthlyReview: return text("Monthly review")
        case .generic: return text("Planned payment")
        case .shown(let name, _, _), .hidden(let name, _):
            return leadDays == 1 ? text("\(name) is due tomorrow") : text("\(name) is due in \(leadDays) days")
        }
    }

    static func body(_ disclosure: SystemSurfaceDueReminder.Disclosure, locale: Locale, leadDays: Int = 1) -> String {
        let text = NativeNotificationText(locale: locale)
        switch disclosure {
        case .monthlyReview: return text("Last month is ready.")
        case .generic, .shown(_, nil, _):
            return leadDays == 1 ? text("Due tomorrow.") : text("Due in \(leadDays) days.")
        case .shown(_, let amount?, let account):
            let value = money(amount, locale: locale)
            return account.map { text("\(value) from \($0).") } ?? text("\(value).")
        case .hidden(_, let account):
            return account.map { text("From \($0). Amounts are hidden.") } ?? text("Amounts are hidden.")
        }
    }

    static func money(_ amount: SystemSurfaceAmount, locale: Locale) -> String {
        let currency = amount.money.currency
        let style = Decimal.FormatStyle.Currency(code: currency.code, locale: locale)
            .precision(.fractionLength(currency.minorUnits))
        let text = amount.money.amount.decimalValue.formatted(style).replacingOccurrences(of: "-", with: "\u{2212}")
        return amount.isEstimated ? "≈\u{00A0}" + text : text
    }

    struct Fire: Equatable {
        let components: DateComponents
        let date: Date
        let leadDays: Int
    }

    static func fire(_ reminder: SystemSurfaceDueReminder, timeZone: TimeZone, now: Date) -> Fire? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        var day = reminder.fireDay
        repeat {
            var components = DateComponents()
            components.calendar = calendar; components.timeZone = timeZone
            components.year = day.year; components.month = day.month
            components.day = day.day; components.hour = reminder.fireHour; components.minute = 0
            if let date = calendar.date(from: components), date > now {
                return .init(components: components, date: date, leadDays: day.days(to: reminder.dueDate))
            }
            do {
                day = try day.adding(days: 1)
            } catch {
                return nil
            }
        } while day < reminder.dueDate
        return nil
    }

    static let lateDelay: TimeInterval = 15 * 60

    static func lateFire(
        _ reminder: SystemSurfaceDueReminder, pending: Date?, timeZone: TimeZone, now: Date
    ) -> Fire? {
        guard reminder.fireDay < reminder.dueDate else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let due = reminder.dueDate
        guard let dueStart = calendar.date(from: DateComponents(year: due.year, month: due.month, day: due.day))
        else { return nil }
        let latest = now.addingTimeInterval(lateDelay + 60)
        let minutes = (now.addingTimeInterval(lateDelay).timeIntervalSinceReferenceDate / 60).rounded(.up)
        let date =
            pending.flatMap { $0 > now && $0 <= latest ? $0 : nil }
            ?? Date(timeIntervalSinceReferenceDate: minutes * 60)
        guard date < dueStart else { return nil }
        var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        components.calendar = calendar; components.timeZone = timeZone
        guard let year = components.year, let month = components.month, let day = components.day,
            let fireDay = FinancialDate(checkedYear: year, month: month, day: day)
        else { return nil }
        return .init(components: components, date: date, leadDays: fireDay.days(to: due))
    }

    static func schedule(
        _ reminders: [SystemSurfaceDueReminder], fired: [String: Date], timeZone: TimeZone, now: Date
    ) -> [(reminder: SystemSurfaceDueReminder, fire: Fire)] {
        reminders.compactMap { reminder in
            let earlier = fired[reminder.id]
            if let earlier, earlier <= now { return nil }
            let fire =
                fire(reminder, timeZone: timeZone, now: now)
                ?? lateFire(reminder, pending: earlier, timeZone: timeZone, now: now)
            return fire.map { (reminder, $0) }
        }
    }

    static func identifier(_ reminder: SystemSurfaceDueReminder, namespace: UUID?) -> String {
        prefix(namespace: namespace) + reminder.id
    }

    static func prefix(namespace: UUID?) -> String {
        namespace.map { base + $0.uuidString + "." } ?? base
    }

    static func owns(_ identifier: String, namespace: UUID?) -> Bool {
        let owner = prefix(namespace: namespace)
        guard identifier.hasPrefix(owner) else { return false }
        return namespace != nil || identifier.dropFirst(owner.count).hasPrefix("due.")
    }
}
