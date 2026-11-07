#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The summary sentences outside Overview (DESIGN.md section 4): the Planning lead, the net worth block of
    /// Capital, a trip or event page, and the work insight detail. Each states one fact that its hero does not show.
    /// Data spans use the label color. Hidden mode names the subject and shows no amount, sign, or direction word.
    struct NativeSentenceText: View {
        let text: Text
        let identifier: String

        var body: some View {
            SummarySentence(chip: nil, size: .card) { _ in text }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(identifier)
        }
    }

    /// One data span: the label color, and ≈ before an estimated amount.
    private func span(_ value: String, estimated: Bool = false) -> Text {
        Text(verbatim: (estimated ? "≈\u{00A0}" : "") + value).foregroundStyle(.primary)
    }

    /// A date does not break between its day and its month (DESIGN.md section 4).
    private func day(_ date: FinancialDate) -> String {
        (NativeFinancialDay.display(date)?.formatted(.dateTime.day().month()) ?? "")
            .replacingOccurrences(of: " ", with: "\u{00A0}")
    }

    @MainActor private var bundle: Bundle { VeyrandiTypography.localizationBundle }

    /// "You spent €372.00 of your €400.00 limit through 24 Sep, with 6 days left."
    struct NativePlanningLeadSentence: View {
        let lead: NativePlanningLead
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            NativeSentenceText(text: text, identifier: "native.planning.lead.sentence")
        }

        private var text: Text {
            let date = span(day(lead.through))
            let days = Text("\(lead.daysLeft) days", bundle: bundle).foregroundStyle(.primary)
            if hidden {
                return lead.daysLeft > 0
                    ? Text("Budget: amounts through \(date) are hidden, with \(days) left.", bundle: bundle)
                    : Text("Budget: amounts through \(date) are hidden.", bundle: bundle)
            }
            let money = Localizer(locale: locale)
            let spent = span(money.money(lead.spent.money), estimated: lead.spent.isEstimated)
            let limit = span(money.money(lead.limit.money), estimated: lead.limit.isEstimated)
            return lead.daysLeft > 0
                ? Text("You spent \(spent) of your \(limit) limit through \(date), with \(days) left.", bundle: bundle)
                : Text("You spent \(spent) of your \(limit) limit through \(date).", bundle: bundle)
        }
    }

    /// The change of the net worth since the last month end, with its cash flow and valuation parts.
    struct NativeNetWorthSentence: View {
        let capital: NativeOverviewCapital
        let period: FinancialDateRange
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            if let text { NativeSentenceText(text: text, identifier: "native.capital.sentence") }
        }

        /// `nil` when the period of the read does not reach today, because its change would not end at the hero.
        private var text: Text? {
            if hidden { return Text("Net worth: amounts as of \(span(day(capital.asOf))) are hidden.", bundle: bundle) }
            guard capital.netWorth != nil else {
                let price = (capital.assets + capital.liabilities).contains { $0.amount == nil && $0.holdingID != nil }
                return price
                    ? Text("Your net worth is incomplete: a current price is unavailable.", bundle: bundle)
                    : Text("Your net worth is incomplete: a current rate is unavailable.", bundle: bundle)
            }
            guard period.contains(capital.asOf), let baseline = try? period.start.adding(days: -1) else { return nil }
            guard let change = capital.monthChange else {
                return Text("Your net worth has no earlier month end to compare with.", bundle: bundle)
            }
            let money = Localizer(locale: locale)
            let end = span(day(baseline))
            if change.isZero { return Text("Your net worth did not change since \(end).", bundle: bundle) }
            let gap = span(
                money.money(change.isNegative ? (try? change.negated()) ?? change : change),
                estimated: capital.isEstimated)
            guard let flow = capital.cashFlow, let valuation = capital.valuationChange else {
                return change.isNegative
                    ? Text("Your net worth fell by \(gap) since \(end).", bundle: bundle)
                    : Text("Your net worth grew by \(gap) since \(end).", bundle: bundle)
            }
            let cash = span(money.money(flow, signed: true), estimated: capital.isEstimated)
            let val = span(money.money(valuation, signed: true))
            return change.isNegative
                ? Text(
                    "Your net worth fell by \(gap) since \(end): \(cash) from cash flow and \(val) from valuation.",
                    bundle: bundle)
                : Text(
                    "Your net worth grew by \(gap) since \(end): \(cash) from cash flow and \(val) from valuation.",
                    bundle: bundle)
        }
    }

    /// The recorded spending of a trip or event against its planned budget, in the currency of the plan.
    struct NativeTripSentence: View {
        let trip: NativeOverviewTrip
        let projection: NativeOverviewTripProjection?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            if let text { NativeSentenceText(text: text, identifier: "native.overview.trip.sentence") }
        }

        private var text: Text? {
            if hidden { return Text("Amounts of this trip or event are hidden.", bundle: bundle) }
            let plan = trip.definition.budget
            guard let spent = projection?.spent, spent.money.currency == plan.currency,
                let difference = try? plan.subtracting(spent.money)
            else { return nil }
            let estimated = projection?.isEstimated == true || spent.quantization.wasRounded
            let money = Localizer(locale: locale)
            if difference.isZero { return Text("Spending matches the plan.", bundle: bundle) }
            if difference.isNegative {
                let over = span(money.money((try? difference.negated()) ?? difference), estimated: estimated)
                return Text("Spending is \(over) over the plan.", bundle: bundle)
            }
            let left = span(money.money(difference), estimated: estimated)
            return trip.isClosed
                ? Text("Spending stayed \(left) under the plan.", bundle: bundle)
                : Text("\(left) of the plan is left.", bundle: bundle)
        }
    }

    /// The share of the net pay that the purchase of a work insight takes.
    struct NativeWorkSentence: View {
        let name: String
        let cost: Money
        /// The formatted share, with ≈ when it is rounded or converted.
        let share: String?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            if let text { NativeSentenceText(text: text, identifier: "native.overview.insight.sentence") }
        }

        private var text: Text? {
            if hidden { return Text("Work equivalent: amounts are hidden.", bundle: bundle) }
            guard let share else { return nil }
            let price = span(Localizer(locale: locale).money(cost))
            return Text("Buying \(span(name)) for \(price) takes \(span(share)) of your net pay.", bundle: bundle)
        }
    }
#endif
