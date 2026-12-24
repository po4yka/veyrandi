import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct NativeIndependenceDraft: Equatable {
    var spending = ""
    var saving = ""
    var savings = ""
    var withdrawal = ""
    var real = ""

    init(_ stored: NativeIndependenceInputs?, locale: Locale) {
        guard let stored else { return }
        spending = LocalizedMoneyInput.compact(stored.spending, locale: locale)
        saving = LocalizedMoneyInput.compact(stored.saving, locale: locale)
        savings = LocalizedMoneyInput.compact(stored.savings, locale: locale)
        withdrawal = NativeIndependenceText.percent(stored.withdrawalPercent, locale: locale)
        real = NativeIndependenceText.percent(stored.realReturnPercent, locale: locale)
    }

    func inputs(currency: Currency?, locale: Locale) -> NativeIndependenceInputs? {
        guard let spent = Self.money(spending, currency, locale), let kept = Self.money(saving, currency, locale),
            let held = Self.money(savings, currency, locale), let rate = Self.percent(withdrawal, locale: locale),
            let growth = Self.percent(real, locale: locale)
        else { return nil }
        do {
            return try NativeIndependenceInputs(
                spending: spent, saving: kept, savings: held, withdrawalPercent: rate, realReturnPercent: growth)
        } catch {
            return nil
        }
    }

    func target(currency: Currency?, locale: Locale) -> Double? {
        guard let spent = Self.money(spending, currency, locale),
            let rate = Self.percent(withdrawal, locale: locale)
        else { return nil }
        return NativeIndependencePreview.target(
            spending: spent.amount.doubleApproximation, withdrawalRate: rate.doubleApproximation / 100)
    }

    func missing(currency: Currency?, locale: Locale) -> String.LocalizationValue? {
        guard currency != nil else { return nil }
        let given: [(title: String.LocalizationValue, valid: Bool)] = [
            ("Yearly spending", Self.money(spending, currency, locale) != nil),
            ("Yearly saving", Self.money(saving, currency, locale) != nil),
            ("Current savings", Self.money(savings, currency, locale) != nil),
            ("Withdrawal rate", Self.percent(withdrawal, locale: locale) != nil),
            ("Real yearly return", Self.percent(real, locale: locale) != nil),
        ]
        return given.contains(where: \.valid) ? given.first { !$0.valid }?.title : nil
    }

    func hasInvalidAmount(currency: Currency?, locale: Locale) -> Bool {
        [spending, saving, savings].contains { Self.rejectsAmount($0, currency, locale) }
    }

    static func rejectsAmount(_ text: String, _ currency: Currency?, _ locale: Locale) -> Bool {
        isTyped(text) && money(text, currency, locale) == nil
    }

    static func rejectsPercent(_ text: String, _ locale: Locale) -> Bool {
        isTyped(text) && percent(text, locale: locale) == nil
    }

    static func percent(_ text: String, locale: Locale) -> ExactDecimal? {
        NativeLocalizedDecimalInput.value(
            complete(text, locale), maximumFractionDigits: 4, localeIdentifier: locale.identifier)
    }

    static func money(_ text: String, _ currency: Currency?, _ locale: Locale) -> Money? {
        currency.flatMap { LocalizedMoneyInput.money(complete(text, locale), currency: $0, locale: locale) }
    }

    private static func complete(_ text: String, _ locale: Locale) -> String {
        let separator = locale.decimalSeparator ?? "."
        return text.count > separator.count && text.hasSuffix(separator)
            ? String(text.dropLast(separator.count)) : text
    }

    private static func isTyped(_ text: String) -> Bool { !["", "-", "\u{2212}"].contains(text) }
}

enum NativeIndependenceText {
    static func percent(_ value: ExactDecimal, locale: Locale) -> String {
        value.decimalValue.formatted(.number.locale(locale).grouping(.never))
    }

    static func share(_ percent: ExactDecimal, locale: Locale) -> String {
        (percent.decimalValue / 100).formatted(.percent.locale(locale).precision(.fractionLength(0...4)))
            .replacingOccurrences(of: "\u{00A0}%", with: "\u{202F}%")
    }

    static func units(_ amount: Double) -> Double {
        let nearest = amount.rounded()
        return abs(amount - nearest) <= 4 * nearest.ulp ? nearest : amount.rounded(.up)
    }

    static func whole(_ amount: Double, currency: Currency, locale: Locale) -> String? {
        let units = units(amount)
        guard abs(units) < 1e36 else { return nil }
        let value = Int64(exactly: units).map { Decimal($0) } ?? Decimal(units)
        return value.formatted(
            .currency(code: currency.code).locale(locale).precision(.fractionLength(0))
        )
        .replacingOccurrences(of: "-", with: "\u{2212}")
    }
}
