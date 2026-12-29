import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct Localizer {
    let locale: Locale

    func callAsFunction(_ value: String.LocalizationValue) -> String {
        String(localized: LocalizedStringResource(value, locale: locale, bundle: .atURL(Bundle.module.bundleURL)))
            .withSinglePeriods
    }

    func callAsFunction(key: StaticString, _ value: String.LocalizationValue) -> String {
        String(
            localized: LocalizedStringResource(
                key, defaultValue: value, locale: locale, bundle: .atURL(Bundle.module.bundleURL))
        ).withSinglePeriods
    }

    func labeled(_ label: String, _ value: String) -> String { self(key: "label.value", "\(label): \(value)") }

    static func endingOnce(_ head: String) -> String {
        head.withSinglePeriods
    }

    func ownershipPercent(_ value: ExactDecimal) -> String {
        value.decimalValue.formatted(.percent.locale(locale).precision(.fractionLength(0...128)))
            .replacingOccurrences(of: "\u{00A0}%", with: "\u{202F}%")
    }

    func capitalAmount(_ money: Money) -> String {
        let parts = money.amount.canonicalString.split(separator: ".", omittingEmptySubsequences: false)
        let scale = max(money.currency.minorUnits, parts.count == 2 ? parts[1].count : 0)
        let style = Decimal.FormatStyle.Currency(code: money.currency.code, locale: locale)
            .precision(.fractionLength(scale))
        return money.amount.decimalValue.formatted(style).replacingOccurrences(of: "-", with: "\u{2212}")
    }

    func capitalAmount(_ quantity: ExactQuantity) -> String? {
        guard case .money(let currency) = quantity.unit else { return nil }
        if let finite = quantity.finiteQuantizedMoney, !finite.quantization.wasRounded {
            return capitalAmount(finite.money)
        }
        let value = quantity.value
        return value.canonicalNumerator + "/" + value.canonicalDenominator + " " + currency.code
    }

    func money(_ money: Money, signed: Bool = false) -> String {
        money.amount.decimalValue.formatted(moneyStyle(money.currency, signed: signed))
            .replacingOccurrences(of: "-", with: "\u{2212}")
    }

    func wholeMoney(_ money: Money) -> String {
        money.amount.decimalValue.formatted(moneyStyle(money.currency, signed: false).precision(.fractionLength(0)))
    }

    func spokenMoney(_ money: Money, signed: Bool = false) -> String {
        LumenFigureParts.spoken(money, signed: signed, locale: locale)
    }

    func spokenMoney(_ money: Money, estimated: Bool, signed: Bool = false, phrase: Bool = false) -> String {
        let value = spokenMoney(money, signed: signed)
        guard estimated else { return value }
        return phrase ? self("life.about \(value)") : self("About \(value)")
    }

    func sentence(_ text: String) -> String {
        text.prefix(1).uppercased(with: locale) + text.dropFirst()
    }

    private func moneyStyle(_ currency: Currency, signed: Bool) -> Decimal.FormatStyle.Currency {
        var style = Decimal.FormatStyle.Currency(code: currency.code, locale: locale)
            .precision(.fractionLength(currency.minorUnits))
        if signed { style = style.sign(strategy: .always(showZero: false)) }
        return style
    }
}

extension Sequence where Element == String {
    func listed(in locale: Locale) -> String {
        joined(separator: Localizer(locale: locale)(key: "list.separator", ", "))
    }
}
