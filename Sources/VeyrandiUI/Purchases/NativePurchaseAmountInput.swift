import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativePurchaseAmountInput {
    enum Setting: Equatable {
        case clear
        case value(Money)
        case invalid
    }

    static func setting(_ text: String, currency: Currency?, locale: Locale) -> Setting {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return .clear }
        guard let currency, let money = try? LocalizedMoneyInput.parse(text, currency: currency, locale: locale),
            !money.isNegative
        else { return .invalid }
        return money.isZero ? .clear : .value(money)
    }

    static func reviewMinimum(reportingCurrency: Currency?, locale: Locale) -> String {
        let minimum = NativePurchaseReviews.minimumAmount
        guard let reportingCurrency else {
            return minimum.decimalValue.formatted(.number.locale(locale))
        }
        return Localizer(locale: locale).money(Money(minimum, currency: reportingCurrency))
    }
}
