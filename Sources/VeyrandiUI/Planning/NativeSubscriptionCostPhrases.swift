import Foundation
import VeyrandiCore

/// The phrases of the cost views that need no view: the stream label, the share detail, and the what-if headline
/// and prompt. They sit in a platform-neutral file, as `NativeRadialPlanText` does, so the host
/// tests can read the assembled text in both languages. A caller formats what only the platform can format (dates,
/// counts, percents) and passes the text; an amount comes as `Money`, so the approximate sign is decided here.
struct NativeSubscriptionCostPhrases {
    let locale: Locale

    private var localizer: Localizer { Localizer(locale: locale) }

    func localized(_ value: String.LocalizationValue) -> String { localizer(value) }

    /// A shown amount. The approximate sign marks an amount that was rounded or converted.
    func amount(_ money: Money, estimated: Bool = false) -> String {
        (estimated ? "≈\u{00A0}" : "") + localizer.money(money)
    }

    // MARK: Charge stream

    /// The new price of a stream row and the first day of its terms, both as text.
    struct PriceChange: Equatable {
        let price: String
        let day: String
    }

    /// One sentence for a row: the name, the word planned, the number of charges, and the first and the last charge.
    /// Price changes follow as one list of "{price} on {day}", joined by the list format of the language, so the
    /// clause is not repeated for each change. Each sentence is a whole phrase of the catalog.
    func streamLabel(name: String, charges: String, first: String, last: String, changes: [PriceChange]) -> String {
        guard !changes.isEmpty else { return localizer("\(name), planned: \(charges), \(first) to \(last)") }
        let list = changes.map { localizer("\($0.price) on \($0.day)") }.formatted(
            .list(type: .and, width: .standard).locale(locale))
        return localizer("\(name), planned: \(charges), \(first) to \(last); price changes to \(list)")
    }

    // MARK: Share of the month

    /// "Planned {part} of {base}": the planned average month, then the recorded total. A planned value keeps the
    /// word Planned in its text (DESIGN.md section 5). Both texts keep the approximate sign that their caller added.
    func shareDetail(part: String, base: String) -> String {
        localizer("Planned \(part) of \(base)")
    }

    // MARK: What if

    /// The headline of an active what-if. The words "about" already hedge the amount of a month, so that amount
    /// carries no approximate sign.
    func whatIfHeadline(saving: Money, perMonth: Money?) -> String {
        let month = perMonth.map { amount($0) } ?? localizer("Unavailable")
        return localizer("Save \(amount(saving)) in 12 months, about \(month) a month")
    }

    /// A switch that is on keeps its subscription in the plan; the person turns one off to leave it out.
    var whatIfPrompt: String { localizer("Turn a subscription off to see the plan without it.") }

    func whatIfLabel(current: String, remaining: String, saving: String) -> String {
        localizer("Current plan \(current); what if \(remaining); saving \(saving)")
    }
}
