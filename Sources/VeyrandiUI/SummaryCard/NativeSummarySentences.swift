#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSentenceText: View {
        let text: Text
        let identifier: String

        var body: some View {
            SummarySentence(chip: nil, size: .card) { _ in text }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(identifier)
        }
    }

    private func span(_ value: String, estimated: Bool = false) -> Text {
        Text(verbatim: (estimated ? "≈\u{00A0}" : "") + value).foregroundStyle(Color.primary)
    }

    private func day(_ date: FinancialDate, locale: Locale, ends: Bool = false) -> String {
        guard let shown = NativeFinancialDay.display(date) else { return "" }
        let short = shown.formatted(.dateTime.day().month().locale(locale))
        let text = ends && short.hasSuffix(".") ? shown.formatted(.dateTime.day().month(.wide).locale(locale)) : short
        return text.replacingOccurrences(of: " ", with: "\u{00A0}")
    }

    @MainActor private var bundle: Bundle { VeyrandiTypography.localizationBundle }

    struct NativePlanningLeadSentence: View {
        let lead: NativePlanningLead
        var selected: NativeBudgetPace.Day?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            NativeSentenceText(text: text(spoken: false), identifier: "native.planning.lead.sentence")
                .accessibilityLabel(text(spoken: true))
        }

        static func time(_ lead: NativePlanningLead, day: NativeBudgetPace.Day?, figures: FigureRenderer)
            -> NativeBudgetTime?
        {
            figures.measure { basis in
                guard let time = lead.pace.shownTime(in: basis, today: lead.through),
                    day.map({ lead.pace.shownTime(in: basis, today: lead.through, after: $0) != nil }) ?? true
                else { return nil }
                return time
            }
        }

        private func text(spoken: Bool) -> Text {
            let date = span(day(lead.through, locale: locale, ends: true))
            let days = Text("\(lead.daysLeft) days", bundle: bundle).foregroundStyle(Color.primary)
            if hidden {
                return lead.daysLeft > 0
                    ? Text("Budget: amounts through \(date) are hidden, with \(days) left.", bundle: bundle)
                    : Text("Budget: amounts through \(date) are hidden.", bundle: bundle)
            }
            let money = Localizer(locale: locale)
            let figure = { (value: String, estimated: Bool) -> Text in
                guard spoken, estimated else { return span(value, estimated: estimated) }
                return span(money("life.about \(value)"))
            }
            var spent = figure(money.money(lead.spent.money), lead.spent.isEstimated)
            var limit = figure(money.money(lead.limit.money), lead.limit.isEstimated)
            if let time = Self.time(lead, day: selected, figures: figures),
                let times = figures.times([
                    FigureEntry(
                        hours: time.spent, money: lead.spent.exact.value, as: .level,
                        estimated: lead.spent.isEstimated),
                    FigureEntry(
                        hours: time.limit, money: lead.limit.exact.value, as: .level,
                        estimated: lead.limit.isEstimated),
                ])
            {
                spent = span(spoken ? times[0].phrase.spoken : times[0].phrase.shown)
                limit = span(spoken ? times[1].limit.spoken : times[1].limit.shown)
            }
            return lead.daysLeft > 0
                ? Text("You spent \(spent) of your \(limit) limit through \(date), with \(days) left.", bundle: bundle)
                : Text("You spent \(spent) of your \(limit) limit through \(date).", bundle: bundle)
        }
    }

    struct NativeNetWorthSentence: View {
        let capital: NativeOverviewCapital
        let period: FinancialDateRange
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            if let text {
                let summary = NativeSentenceText(text: text, identifier: "native.capital.sentence")
                if !hidden, capital.netWorth != nil, period.contains(capital.asOf), capital.monthChange != nil,
                    let flow = capital.cashFlow, let valuation = capital.valuationChange
                {
                    DisclosureGroup {
                        LabeledContent {
                            LumenMoneyText(money: flow, size: .row, signed: true, estimated: capital.cashFlowEstimated)
                        } label: {
                            Text.shell("Cash flow")
                        }
                        LabeledContent {
                            LumenMoneyText(
                                money: valuation, size: .row, signed: true, estimated: capital.valuationEstimated)
                        } label: {
                            Text.shell("Valuation change")
                        }
                    } label: {
                        summary
                    }
                    .accessibilityIdentifier("native.capital.sentence")
                } else {
                    summary
                }
            }
        }

        private var text: Text? {
            if hidden {
                let asOf = span(day(capital.asOf, locale: locale))
                return Text("Net worth: amounts as of \(asOf) are hidden.", bundle: bundle)
            }
            guard capital.netWorth != nil else {
                let positions = capital.assets + capital.liabilities
                let price = positions.contains { $0.gap == .price }
                guard price || positions.contains(where: { $0.gap == .rate }) else {
                    return Text("Some values are unavailable. Open the source to check its basis.", bundle: bundle)
                }
                return price
                    ? Text("Your net worth is incomplete: a current price is unavailable.", bundle: bundle)
                    : Text("Your net worth is incomplete: a current rate is unavailable.", bundle: bundle)
            }
            if capital.comparisonGap == .future { return Text("This period has not started.", bundle: bundle) }
            guard period.contains(capital.asOf), let baseline = period.start.addingDaysIfInRange(-1) else { return nil }
            guard let change = capital.monthChange else {
                if capital.comparisonGap == .incomplete {
                    return Text("Some values are unavailable. Open the source to check its basis.", bundle: bundle)
                }
                return Text("Your net worth has no earlier month end to compare with.", bundle: bundle)
            }
            let money = Localizer(locale: locale)
            let end = span(day(baseline, locale: locale, ends: true))
            if change.isZero { return Text("Your net worth did not change since \(end).", bundle: bundle) }
            let gap = span(
                money.money(change.isNegative ? change.negated() : change),
                estimated: capital.changeEstimated)
            return change.isNegative
                ? Text("Your net worth fell by \(gap) since \(end).", bundle: bundle)
                : Text("Your net worth grew by \(gap) since \(end).", bundle: bundle)
        }
    }

    struct NativeTripSentence: View {
        let trip: NativeOverviewTrip
        let projection: NativeOverviewTripProjection?
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            if let text { NativeSentenceText(text: text, identifier: "native.overview.trip.sentence") }
        }

        private var text: Text? {
            if hidden { return Text("Amounts of this trip or event are hidden.", bundle: bundle) }
            let plan = trip.definition.budget
            guard let spent = projection?.spent, spent.money.currency == plan.currency,
                let difference = plan.subtractingIfAvailable(spent.money)
            else { return nil }
            if let time = figures.trip(trip, projection, today: today),
                let left = NativeLifeTime.difference(time.limit, time.spent)
            {
                guard
                    let shown = figures.text(
                        FigureEntry(hours: left, money: ExactRational(difference.amount), as: .cost))?.shown
                else { return nil }
                if left.isZero { return Text("Spending matches the plan.", bundle: bundle) }
                if left.isNegative {
                    return Text("Spending is \(span(shown, estimated: false)) over the plan.", bundle: bundle)
                }
                return trip.isClosed
                    ? Text("Spending stayed \(span(shown, estimated: false)) under the plan.", bundle: bundle)
                    : Text("\(span(shown, estimated: false)) of the plan is left.", bundle: bundle)
            }
            let estimated = projection?.isEstimated == true || spent.quantization.wasRounded
            let money = Localizer(locale: locale)
            if difference.isZero { return Text("Spending matches the plan.", bundle: bundle) }
            if difference.isNegative {
                let over = span(money.money(difference.negated()), estimated: estimated)
                return Text("Spending is \(over) over the plan.", bundle: bundle)
            }
            let left = span(money.money(difference), estimated: estimated)
            return trip.isClosed
                ? Text("Spending stayed \(left) under the plan.", bundle: bundle)
                : Text("\(left) of the plan is left.", bundle: bundle)
        }
    }

    struct NativeWorkSentence: View {
        let name: String
        let cost: Money
        let share: String?
        var gross = false
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            if let text { NativeSentenceText(text: text, identifier: "native.overview.insight.sentence") }
        }

        private var text: Text? {
            if hidden { return Text("Work equivalent: amounts are hidden.", bundle: bundle) }
            guard let share else { return nil }
            let price = span(Localizer(locale: locale).money(cost))
            return gross
                ? Text("Buying \(span(name)) for \(price) takes \(span(share)) of your gross pay.", bundle: bundle)
                : Text("Buying \(span(name)) for \(price) takes \(span(share)) of your net pay.", bundle: bundle)
        }
    }
#endif
