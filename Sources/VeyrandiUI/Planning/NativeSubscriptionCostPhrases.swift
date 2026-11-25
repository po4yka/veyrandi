import Foundation
import VeyrandiCore

struct NativeSubscriptionCostPhrases {
    let locale: Locale

    private var localizer: Localizer { Localizer(locale: locale) }

    func localized(_ value: String.LocalizationValue) -> String { localizer(value) }

    func amount(_ money: Money, estimated: Bool = false) -> String {
        (estimated ? "≈\u{00A0}" : "") + localizer.money(money)
    }

    struct PriceChange: Equatable {
        let price: String
        let day: String
    }

    func streamLabel(name: String, charges: String, first: String, last: String, changes: [PriceChange]) -> String {
        guard !changes.isEmpty else { return localizer("\(name), planned: \(charges), \(first) to \(last)") }
        let list = changes.map { localizer("\($0.price) on \($0.day)") }.formatted(
            .list(type: .and, width: .standard).locale(locale))
        return localizer("\(name), planned: \(charges), \(first) to \(last); price changes to \(list)")
    }

    func shareDetail(part: String, base: String) -> String {
        localizer("Planned \(part) of \(base)")
    }

    func whatIfHeadline(saving: Money, perMonth: Money?) -> String {
        let month = perMonth.map { amount($0) } ?? localizer("Unavailable")
        return localizer("Save \(amount(saving)) in 12 months, about \(month) a month")
    }

    var whatIfPrompt: String { localizer("Turn a subscription off to see the plan without it.") }

    func whatIfLabel(current: String, remaining: String, saving: String) -> String {
        localizer("Current plan \(current); what if \(remaining); saving \(saving)")
    }
}
