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
}
