import Foundation
import VeyrandiApplication
import VeyrandiCore

/// Strings, amounts, and dates of system surfaces in the snapshot locale.
///
/// The surfaces follow the language that the person chose in the app, not the language of the extension process,
/// so every lookup sets the locale. The `SystemSurfaces` table is compiled into the app and the widget extension,
/// so the main bundle of each process holds it.
struct SystemSurfaceText {
    enum Precision: Hashable, Sendable {
        /// Small and Lock Screen surfaces.
        case whole
        case exact
    }

    /// One run of a figure. A symbol run holds the currency and its space; the view draws it smaller.
    struct Run: Hashable, Sendable {
        let text: String
        let isSymbol: Bool
    }

    let locale: Locale

    init(localeIdentifier: String) {
        locale = Locale(identifier: localeIdentifier)
    }

    /// A string in the device language, for text that the system shows before a snapshot exists, such as the
    /// widget gallery.
    static func current(_ value: String.LocalizationValue) -> String {
        SystemSurfaceText(localeIdentifier: Locale.current.identifier)(value)
    }

    func callAsFunction(_ value: String.LocalizationValue) -> String {
        String(localized: LocalizedStringResource(value, table: "SystemSurfaces", locale: locale, bundle: .main))
    }

    /// Facts of a caption in one string. The separator is a localized phrase, so a language can change it.
    func facts(_ parts: [String]) -> String {
        guard let first = parts.first else { return "" }
        return parts.dropFirst().reduce(first) { self("\($0) · \($1)") }
    }

    /// Clauses of a spoken label, separated by a semicolon.
    func clauses(_ parts: [String]) -> String {
        guard let first = parts.first else { return "" }
        return parts.dropFirst().reduce(first) { self("\($0); \($1)") }
    }

    // MARK: Amounts

    /// The runs of an amount in the system currency format. A nil amount gives the hidden mask: the currency in
    /// locale order and four dots, with no sign. A hyphen-minus becomes U+2212.
    func runs(_ money: Money?, currency: Currency, precision: Precision, signed: Bool = false) -> [Run] {
        let digits = precision == .whole ? 0 : currency.minorUnits
        var style = Decimal.FormatStyle.Currency(code: currency.code, locale: locale).precision(.fractionLength(digits))
        if signed, money != nil { style = style.sign(strategy: .always(showZero: false)) }
        var value = money?.amount.decimalValue ?? 0
        if precision == .whole {
            var exact = value
            NSDecimalRound(&value, &exact, 0, .bankers)
        }
        // A value that rounds to zero shows no sign, so a small negative amount never reads as "−€0".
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

    /// An amount as plain text. An estimated amount starts with "≈" and a no-break space.
    func money(_ amount: SystemSurfaceAmount, precision: Precision, signed: Bool = false) -> String {
        let text = runs(amount.money, currency: amount.money.currency, precision: precision, signed: signed)
            .map(\.text).joined()
        return amount.isEstimated ? "≈\u{00A0}" + text : text
    }

    /// The hidden mask of an amount in a currency, such as "€••••". Hidden mode shows no "≈".
    func mask(currencyCode: String) -> String {
        guard let currency = try? Currency(code: currencyCode) else { return "••••" }
        return runs(nil, currency: currency, precision: .whole).map(\.text).joined()
    }

    /// The exact amount for VoiceOver, with "minus", "plus", and "about" as words.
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

    // MARK: Dates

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

    /// "24 Sep".
    func dayMonth(_ day: FinancialDate) -> String { date(day).formatted(dateStyle.day().month(.abbreviated)) }

    /// "Sat 26 Sep".
    func weekdayDayMonth(_ day: FinancialDate) -> String {
        date(day).formatted(dateStyle.weekday(.abbreviated).day().month(.abbreviated))
    }

    /// "Saturday 26 September", for VoiceOver.
    func spokenDay(_ day: FinancialDate) -> String {
        date(day).formatted(dateStyle.weekday(.wide).day().month(.wide))
    }

    /// "26 September", for VoiceOver. Russian uses the genitive month, as in "с 31 августа".
    func spokenDayMonth(_ day: FinancialDate) -> String {
        date(day).formatted(dateStyle.day().month(.wide))
    }

    /// "Sep".
    func monthShort(_ day: FinancialDate) -> String { date(day).formatted(dateStyle.month(.abbreviated)) }

    /// "September".
    func monthName(_ day: FinancialDate) -> String { date(day).formatted(dateStyle.month(.wide)) }

    /// "Sep 2026".
    func monthYear(_ day: FinancialDate) -> String {
        date(day).formatted(dateStyle.month(.abbreviated).year())
    }

    /// "3–9 Oct".
    func range(_ range: FinancialDateRange) -> String {
        let style = Date.IntervalFormatStyle(locale: locale, calendar: calendar, timeZone: .gmt)
        return (date(range.start)..<date(range.end)).formatted(style.day().month(.abbreviated))
    }

    /// "08:12" in the zone of the snapshot.
    func time(_ instant: Date, timeZoneID: String) -> String {
        var style = Date.FormatStyle(locale: locale, calendar: calendar).hour().minute()
        style.timeZone = TimeZone(identifier: timeZoneID) ?? .current
        return instant.formatted(style)
    }
}
