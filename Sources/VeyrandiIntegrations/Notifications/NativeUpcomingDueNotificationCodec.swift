import Foundation
import VeyrandiApplication
import VeyrandiCore

/// The text and the fire time of an upcoming-due reminder. The disclosure is already projected for privacy, so the
/// codec never adds a name or an amount that the projection removed.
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

    /// An exact amount in the locale order, with "≈" for a converted or estimated value.
    static func money(_ amount: SystemSurfaceAmount, locale: Locale) -> String {
        let currency = amount.money.currency
        let style = Decimal.FormatStyle.Currency(code: currency.code, locale: locale)
            .precision(.fractionLength(currency.minorUnits))
        let text = amount.money.amount.decimalValue.formatted(style).replacingOccurrences(of: "-", with: "\u{2212}")
        return amount.isEstimated ? "≈\u{00A0}" + text : text
    }

    /// The reminder hour on the fire day in `timeZone`, or nil when that time is not after `now`.
    static func fireDate(_ reminder: SystemSurfaceDueReminder, timeZone: TimeZone, now: Date) -> DateComponents? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        var components = DateComponents()
        components.calendar = calendar; components.timeZone = timeZone
        components.year = reminder.fireDay.year; components.month = reminder.fireDay.month
        components.day = reminder.fireDay.day; components.hour = reminder.fireHour; components.minute = 0
        guard let date = calendar.date(from: components), date > now else { return nil }
        return components
    }

    static func identifier(_ reminder: SystemSurfaceDueReminder, namespace: UUID?) -> String {
        prefix(namespace: namespace) + reminder.id
    }

    /// The prefix of the owned requests. A test namespace keeps its requests apart from the real ones.
    static func prefix(namespace: UUID?) -> String {
        namespace.map { base + $0.uuidString + "." } ?? base
    }

    /// True for a request of this owner. Real requests continue with the reminder identifier, which starts with "due.".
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

    /// The choices of the lead time are 1 to 3 days, so "дня" is the only Russian plural form after 2 and 3.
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
