public import Foundation
import VeyrandiApplication
public import VeyrandiCore

/// Strict amount entry. The draft remains owned by the form when parsing fails.
public enum LocalizedMoneyInput {
    public static func parse(_ text: String, currency: Currency, locale: Locale) throws -> Money {
        let value = try NativeLocalizedDecimalInput.parse(
            text, maximumFractionDigits: currency.minorUnits, localeIdentifier: locale.identifier)
        let money = Money(value, currency: currency)
        try money.requireEntryPrecision()
        return money
    }

    /// The field text for an amount that a form fills in: this parser reads it back in the same locale.
    public static func text(_ money: Money, locale: Locale) -> String {
        money.amount.decimalValue.formatted(
            .number.locale(locale).grouping(.never).precision(.fractionLength(money.currency.minorUnits)))
    }
}
