import Foundation
import VeyrandiApplication
import VeyrandiCore

/// The amounts that the purchase settings read and state.
enum NativePurchaseAmountInput {
    /// What a typed settings amount asks for.
    enum Setting: Equatable {
        /// Empty text or zero: the setting is removed.
        case clear
        case value(Money)
        /// The text is not an amount. The stored setting and the typed text stay.
        case invalid
    }

    static func setting(_ text: String, currency: Currency?, locale: Locale) -> Setting {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return .clear }
        guard let currency, let money = try? LocalizedMoneyInput.parse(text, currency: currency, locale: locale),
            !money.isNegative
        else { return .invalid }
        return money.isZero ? .clear : .value(money)
    }

    /// The review minimum as the screens state it: an amount of the reporting currency. With no reporting currency
    /// a purchase compares in its own currency, so the text is the number alone.
    static func reviewMinimum(reportingCurrency: Currency?, locale: Locale) -> String {
        let minimum = NativePurchaseReviews.minimumAmount
        guard let reportingCurrency else {
            return minimum.decimalValue.formatted(.number.locale(locale))
        }
        return Localizer(locale: locale).money(Money(minimum, currency: reportingCurrency))
    }
}
