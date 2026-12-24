import Foundation
import VeyrandiApplication
import VeyrandiCore

struct SystemSurfaceText {
    enum Precision: Hashable, Sendable {
        case whole
        case exact
    }

    struct Run: Hashable, Sendable {
        let text: String
        let isSymbol: Bool
    }

    let locale: Locale

    init(localeIdentifier: String) {
        locale = Locale(identifier: localeIdentifier)
    }

    static func current(_ value: String.LocalizationValue) -> String {
        SystemSurfaceText(localeIdentifier: Locale.current.identifier)(value)
    }

    func callAsFunction(_ value: String.LocalizationValue) -> String {
        String(localized: LocalizedStringResource(value, table: "SystemSurfaces", locale: locale, bundle: .main))
            .withSinglePeriods
    }

    func facts(_ parts: [String]) -> String {
        guard let first = parts.first else { return "" }
        return parts.dropFirst().reduce(first) { self("\($0) · \($1)") }
    }

    func clauses(_ parts: [String]) -> String {
        guard let first = parts.first else { return "" }
        return parts.dropFirst().reduce(first) { self("\($0); \($1)") }
    }

    func runs(_ money: Money?, currency: Currency, precision: Precision, signed: Bool = false) -> [Run] {
        let digits = precision == .whole ? 0 : currency.minorUnits
        var style = Decimal.FormatStyle.Currency(code: currency.code, locale: locale).precision(.fractionLength(digits))
        if signed, money != nil { style = style.sign(strategy: .always(showZero: false)) }
        var value = money?.amount.decimalValue ?? 0
        if precision == .whole {
            var exact = value
            NSDecimalRound(&value, &exact, 0, .bankers)
        }
        if value == 0 { value = 0 }
        let formatted = value.formatted(style.attributed)
        var runs: [Run] = []
        var placedMask = false
        for run in formatted.runs {
            let piece = String(formatted[run.range].characters)
            let isNumber = run.numberPart != nil || (run.numberSymbol != nil && run.numberSymbol != .currency)
            if !isNumber {
                runs.append(Run(text: piece, isSymbol: true))
            } else if money == nil {
                guard run.numberSymbol != .sign, !placedMask else { continue }
                placedMask = true
                runs.append(Run(text: "••••", isSymbol: false))
            } else {
                runs.append(Run(text: piece.replacingOccurrences(of: "-", with: "\u{2212}"), isSymbol: false))
            }
        }
        return runs
    }

    func money(_ amount: SystemSurfaceAmount, precision: Precision, signed: Bool = false) -> String {
        let text = runs(amount.money, currency: amount.money.currency, precision: precision, signed: signed)
            .map(\.text).joined()
        return amount.isEstimated ? "≈\u{00A0}" + text : text
    }

    func mask(currencyCode: String) -> String {
        guard let currency = Currency(isoCode: currencyCode) else { return "••••" }
        return runs(nil, currency: currency, precision: .whole).map(\.text).joined()
    }

    func spoken(_ amount: SystemSurfaceAmount, signed: Bool = false) -> String {
        let currency = amount.money.currency
        let style = Decimal.FormatStyle.Currency(code: currency.code, locale: locale)
            .precision(.fractionLength(currency.minorUnits))
        var text = amount.money.amount.decimalValue.magnitude.formatted(style)
        if amount.money.isNegative {
            text = self("minus \(text)")
        } else if signed, amount.money.isPositive {
            text = self("plus \(text)")
        }
        return amount.isEstimated ? self("about \(text)") : text
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.locale = locale
        return calendar
    }

    private var dateStyle: Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: calendar, timeZone: .gmt)
    }

    func date(_ day: FinancialDate) -> Date {
        calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day)) ?? .distantPast
    }

    func dayMonth(_ day: FinancialDate) -> String { date(day).formatted(dateStyle.day().month(.abbreviated)) }

    func weekdayDayMonth(_ day: FinancialDate) -> String {
        date(day).formatted(dateStyle.weekday(.abbreviated).day().month(.abbreviated))
    }

    func spokenDay(_ day: FinancialDate) -> String {
        date(day).formatted(dateStyle.weekday(.wide).day().month(.wide))
    }

    func spokenDayMonth(_ day: FinancialDate) -> String {
        date(day).formatted(dateStyle.day().month(.wide))
    }

    func monthShort(_ day: FinancialDate) -> String { date(day).formatted(dateStyle.month(.abbreviated)) }

    func monthName(_ day: FinancialDate) -> String { date(day).formatted(dateStyle.month(.wide)) }

    func monthYear(_ day: FinancialDate) -> String {
        date(day).formatted(dateStyle.month(.abbreviated).year())
    }

    func range(_ range: FinancialDateRange) -> String {
        let style = Date.IntervalFormatStyle(locale: locale, calendar: calendar, timeZone: .gmt)
        return (date(range.start)..<date(range.end)).formatted(style.day().month(.abbreviated))
    }

    func time(_ instant: Date, timeZoneID: String) -> String {
        var style = Date.FormatStyle(locale: locale, calendar: calendar).hour().minute()
        style.timeZone = TimeZone(identifier: timeZoneID) ?? .current
        return instant.formatted(style)
    }
}
