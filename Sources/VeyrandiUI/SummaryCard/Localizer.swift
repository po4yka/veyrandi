import Foundation
import VeyrandiCore

/// Resolves the card strings for one locale from the `VeyrandiUI` catalog.
///
/// `String(localized:locale:bundle:)` does not select the translation by its locale argument, so every lookup goes
/// through a `LocalizedStringResource` with its locale set.
struct Localizer {
    let locale: Locale

    func callAsFunction(_ value: String.LocalizationValue) -> String {
        String(localized: LocalizedStringResource(value, locale: locale, bundle: .atURL(Bundle.module.bundleURL)))
    }

    /// A string with an explicit key, for two shapes that share an English format.
    func callAsFunction(key: StaticString, _ value: String.LocalizationValue) -> String {
        String(
            localized: LocalizedStringResource(
                key, defaultValue: value, locale: locale, bundle: .atURL(Bundle.module.bundleURL)))
    }

    /// A label head that ends with the period: a period that ends with an abbreviation, such as "сент.", also ends
    /// the head, so the head does not add a second dot.
    static func endingOnce(_ head: String) -> String {
        head.hasSuffix("..") ? String(head.dropLast()) : head
    }

    /// Ownership is an exact ratio; its percent representation retains the original supported scale.
    func ownershipPercent(_ value: ExactDecimal) -> String {
        value.decimalValue.formatted(.percent.locale(locale).precision(.fractionLength(0...128)))
            .replacingOccurrences(of: "\u{00A0}%", with: "\u{202F}%")
    }

    /// Original capital amounts retain their exact scale, independent of cash entry precision.
    func capitalAmount(_ money: Money) -> String {
        let parts = money.amount.canonicalString.split(separator: ".", omittingEmptySubsequences: false)
        let scale = max(money.currency.minorUnits, parts.count == 2 ? parts[1].count : 0)
        let style = Decimal.FormatStyle.Currency(code: money.currency.code, locale: locale)
            .precision(.fractionLength(scale))
        return money.amount.decimalValue.formatted(style).replacingOccurrences(of: "-", with: "\u{2212}")
    }

    /// A non-terminating remaining basis stays an exact reduced fraction with its currency.
    func capitalAmount(_ quantity: ExactQuantity) -> String? {
        guard case .money(let currency) = quantity.unit else { return nil }
        let finite = try? MoneyCalculations.quantize(quantity, using: .init(scale: 127))
        if let finite, !finite.quantization.wasRounded {
            return capitalAmount(finite.money)
        }
        let value = quantity.value
        return value.canonicalNumerator + "/" + value.canonicalDenominator + " " + currency.code
    }

    /// An exact amount in the system currency format; a sign appears only when `signed` is true.
    func money(_ money: Money, signed: Bool = false) -> String {
        money.amount.decimalValue.formatted(moneyStyle(money.currency, signed: signed))
            .replacingOccurrences(of: "-", with: "\u{2212}")
    }

    /// The same exact amount with a full localized currency name for accessibility.
    func spokenMoney(_ money: Money, signed: Bool = false) -> String {
        money.amount.decimalValue.formatted(moneyStyle(money.currency, signed: signed).presentation(.fullName))
            .replacingOccurrences(of: "-", with: "\u{2212}", options: .anchored)
    }

    private func moneyStyle(_ currency: Currency, signed: Bool) -> Decimal.FormatStyle.Currency {
        var style = Decimal.FormatStyle.Currency(code: currency.code, locale: locale)
            .precision(.fractionLength(currency.minorUnits))
        if signed { style = style.sign(strategy: .always(showZero: false)) }
        return style
    }
}
