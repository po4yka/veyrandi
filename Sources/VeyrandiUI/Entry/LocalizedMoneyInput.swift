public import Foundation
import VeyrandiApplication
public import VeyrandiCore

public enum LocalizedMoneyInput {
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

    public static func text(_ money: Money, locale: Locale) -> String {
        money.amount.decimalValue.formatted(
            .number.locale(locale).grouping(.never).precision(.fractionLength(money.currency.minorUnits)))
    }
}
