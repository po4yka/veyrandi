public import Foundation
import VeyrandiApplication
public import VeyrandiCore

public enum LocalizedMoneyInput {
    public static func retained(_ text: String, from previous: Currency?, to next: Currency?) -> String {
        guard let previous, previous == next else { return "" }
        return text
    }

    public static func parse(_ text: String, currency: Currency, locale: Locale) throws -> Money {
        let value = try NativeLocalizedDecimalInput.parse(
            text, maximumFractionDigits: currency.minorUnits, localeIdentifier: locale.identifier)
        let money = Money(value, currency: currency)
        try money.requireEntryPrecision()
        return money
    }

    public static func money(_ text: String, currency: Currency, locale: Locale) -> Money? {
        guard
            let value = NativeLocalizedDecimalInput.value(
                text, maximumFractionDigits: currency.minorUnits, localeIdentifier: locale.identifier)
        else { return nil }
        let money = Money(value, currency: currency)
        return money.hasEntryPrecision ? money : nil
    }

    package static func grouped(_ raw: String, currency: Currency, locale: Locale) -> String? {
        guard let amount = money(raw, currency: currency, locale: locale) else { return nil }
        let parts = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: locale.decimalSeparator ?? ".")
        let scale = parts.count == 2 ? parts[1].count : 0
        return amount.amount.decimalValue.formatted(
            .number.locale(locale).grouping(.automatic).precision(.fractionLength(scale)))
    }

    package static func compact(_ value: Money, locale: Locale) -> String {
        value.amount.decimalValue.formatted(
            .number.locale(locale).grouping(.never).precision(.fractionLength(0...value.currency.minorUnits)))
    }

    public static func text(_ money: Money, locale: Locale) -> String {
        money.amount.decimalValue.formatted(
            .number.locale(locale).grouping(.never).precision(.fractionLength(money.currency.minorUnits)))
    }
}
