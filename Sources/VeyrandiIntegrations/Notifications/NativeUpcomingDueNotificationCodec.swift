import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeUpcomingDueNotificationCodec {
    static let base = "dev.po4yka.veyrandi.upcoming-due."

    static func language(_ locale: Locale) -> AppLanguage {
        locale.language.languageCode?.identifier == "ru" ? .russian : .english
    }

    static func title(
        _ disclosure: SystemSurfaceDueReminder.Disclosure, language: AppLanguage, leadDays: Int = 1
    ) -> String {
        switch (disclosure, language) {
        case (.monthlyReview, .english): "Monthly review"
        case (.monthlyReview, .russian): "Обзор месяца"
        case (.generic, .english): "Planned payment"
        case (.generic, .russian): "Плановый платёж"
        case (.shown(let name, _, _), .english), (.hidden(let name, _), .english):
            "\(name) is due \(when(leadDays, language: .english))"
        case (.shown(let name, _, _), .russian), (.hidden(let name, _), .russian):
            "\(capitalized(when(leadDays, language: .russian))) платёж: \(name)"
        }
    }

    static func body(
        _ disclosure: SystemSurfaceDueReminder.Disclosure, locale: Locale, leadDays: Int = 1
    ) -> String {
        let language = language(locale)
        switch disclosure {
        case .monthlyReview:
            return language == .russian ? "Прошлый месяц готов." : "Last month is ready."
        case .generic:
            return due(leadDays, language: language)
        case .shown(_, let amount?, let account):
            let value = money(amount, locale: locale)
            switch (language, account) {
            case (.english, let account?): return "\(value) from \(account)."
            case (.russian, let account?): return "\(value) со счёта \(account)."
            case (_, nil): return "\(value)."
            }
        case .shown(_, nil, _):
            return due(leadDays, language: language)
        case .hidden(_, let account):
            return hidden(account: account, language: language)
        }
    }

    private static func hidden(account: String?, language: AppLanguage) -> String {
        switch (language, account) {
        case (.english, let account?): "From \(account). Amounts are hidden."
        case (.russian, let account?): "Со счёта \(account). Суммы скрыты."
        case (.english, nil): "Amounts are hidden."
        case (.russian, nil): "Суммы скрыты."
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

    private static func due(_ leadDays: Int, language: AppLanguage) -> String {
        switch language {
        case .english: "Due \(when(leadDays, language: language))."
        case .russian: "Срок \(when(leadDays, language: language))."
        }
    }

    private static func when(_ leadDays: Int, language: AppLanguage) -> String {
        switch (leadDays, language) {
        case (1, .english): "tomorrow"
        case (1, .russian): "завтра"
        case (_, .english): "in \(leadDays) days"
        case (_, .russian): "через \(leadDays) дня"
        }
    }

    private static func capitalized(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }
}
