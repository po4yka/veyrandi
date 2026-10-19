#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The two views of the 12-month plan.
    enum NativeSubscriptionPlanMode: String, CaseIterable, Hashable {
        case month, subscription
    }

    /// The text of the plan in one place: the readout above the plot, the labels of the spokes, and the caption.
    /// Every amount is the formatter text of the exact value; a planned value keeps the word planned.
    struct NativeSubscriptionPlanText {
        let locale: Locale

        private var localizer: Localizer { Localizer(locale: locale) }

        func localized(_ value: String.LocalizationValue) -> String { localizer(value) }

        func amount(_ money: Money) -> String { localizer.money(money) }

        func spokenAmount(_ money: Money) -> String {
            OverviewPresentation.spoken(money, estimated: false, locale: locale)
        }

        func charges(_ count: Int) -> String { localizer("\(count) charges") }

        func monthName(_ start: FinancialDate) -> String {
            NativeFinancialDay.display(start)?.formatted(.dateTime.month(.wide).locale(locale)) ?? ""
        }

        func monthTitle(_ start: FinancialDate) -> String {
            NativeFinancialDay.display(start)?.formatted(.dateTime.month(.wide).year().locale(locale)) ?? ""
        }

        /// Three letters fit a spoke label at the largest text size (root mockup `scShort`).
        func monthMark(_ start: FinancialDate) -> String {
            let abbreviated = NativeFinancialDay.display(start)?.formatted(.dateTime.month(.abbreviated).locale(locale))
            return String((abbreviated ?? "").replacingOccurrences(of: ".", with: "").prefix(3))
        }

        func day(_ date: FinancialDate) -> String {
            NativeFinancialDay.display(date)?.formatted(.dateTime.day().month().locale(locale)) ?? ""
        }

        func fullDay(_ date: FinancialDate) -> String {
            NativeFinancialDay.display(date)?.formatted(.dateTime.day().month(.wide).year().locale(locale)) ?? ""
        }

        /// The sentence that names the end of the plan. A Russian date ends with an abbreviation, so the final period
        /// is not doubled.
        func planEnds(_ date: FinancialDate) -> String {
            Localizer.endingOnce(localizer("The plan ends on \(fullDay(date))."))
        }

        /// The 12 months of the plan. The system interval format keeps the month names in the case of the language.
        func range(_ plan: NativeSubscriptionPlan) -> String {
            let style = Date.IntervalFormatStyle(locale: locale).month(.wide).year()
            let opening = NativeFinancialDay.display(plan.window.start)
            let closing = NativeFinancialDay.display(plan.window.end)
            return opening.flatMap { first in closing.map { style.format(first..<$0) } } ?? ""
        }

        /// The range, the word planned, and the charge count (DESIGN.md section 5: a planned value keeps the word).
        func caption(_ plan: NativeSubscriptionPlan) -> String {
            [range(plan), localizer("planned"), charges(plan.chargeCount)].joined(separator: " · ")
        }

        /// The largest month at rest. The spoken form names the amount in words for the text summary.
        func peak(_ peak: NativeSubscriptionMonthPeak, spoken: Bool = false) -> String {
            switch peak {
            case .sameEachMonth: return localizer("Same each month")
            case .largest(let month):
                let shown = spoken ? spokenAmount(month.total) : amount(month.total)
                return localizer("Largest in \(monthName(month.start)): \(shown)")
            case .tied(let count, let total):
                let shown = spoken ? spokenAmount(total) : amount(total)
                return localizer("Largest in \(count) months: \(shown)")
            }
        }

        /// The text summary of the plot for the audio graph: the 12-month total with its label, the caption, and the
        /// largest month or the largest subscription of the mode that the plot shows.
        func summary(_ plan: NativeSubscriptionPlan, mode: NativeSubscriptionPlanMode) -> String {
            guard let total = plan.total else { return "" }
            var parts = [localizer("Next 12 months") + ": " + spokenAmount(total), caption(plan)]
            switch mode {
            case .month:
                if let peak = plan.peak { parts.append(self.peak(peak, spoken: true)) }
            case .subscription:
                if let row = plan.rows.first, let share = shareOfTotal(row) {
                    parts.append(localizer("Largest") + ": " + row.name + ", " + share)
                }
            }
            return parts.joined(separator: ". ")
        }

        func largestCharge(_ charge: NativeSubscriptionCharge) -> String {
            localizer("Largest charge: \(charge.name), \(amount(charge.amount))")
        }

        /// The whole percent of the 12-month total; the spoken value equals the shown value.
        func share(_ row: NativeSubscriptionPlanRow) -> String? {
            row.percent.map {
                OverviewPresentation.percentage(ExactDecimal(integer: Int64($0)), locale: locale, compact: true)
            }
        }

        func shareOfTotal(_ row: NativeSubscriptionPlanRow) -> String? {
            share(row).map { localizer("\($0) of the 12-month total") }
        }

        func monthLabel(_ month: NativeSubscriptionPlanMonth) -> String {
            localizer(
                "\(monthTitle(month.start)), planned \(spokenAmount(month.total)), \(charges(month.charges.count))")
        }

        func subscriptionLabel(_ row: NativeSubscriptionPlanRow) -> String {
            localizer("\(row.name), planned \(spokenAmount(row.total)) in 12 months, \(charges(row.chargeCount))")
        }
    }

    /// The readout above the radial plan in the Health idiom of Over time (DESIGN.md section 5): a small label, the
    /// large value, a dates line, and a line of parts. At rest it shows the average month and the largest month, or
    /// the largest subscription; a selection shows its planned amount, charge count, and largest charge.
    struct NativeSubscriptionPlanReadout: View {
        let plan: NativeSubscriptionPlan
        let mode: NativeSubscriptionPlanMode
        let month: String?
        let subscription: String?
        @Environment(\.locale) private var locale

        private var text: NativeSubscriptionPlanText { .init(locale: locale) }

        var body: some View {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.chart.subscriptionPlan.readout")
        }

        @ViewBuilder private var content: some View {
            switch mode {
            case .month:
                if let selected = month.flatMap(plan.month) { selectedMonth(selected) } else { monthAtRest }
            case .subscription:
                if let row = plan.rows.first(where: { $0.subscriptionID.rawValue.uuidString == subscription }) {
                    subscriptionReadout(row, label: "Planned amount", planned: false)
                } else if let row = plan.rows.first {
                    subscriptionReadout(row, label: "Largest", planned: true)
                }
            }
        }

        private var monthAtRest: some View {
            NativeChartReadout(
                label: Text.shell("Average a month"), money: OverviewPresentation.money(plan.averageMonth),
                estimated: OverviewPresentation.wasRounded(plan.averageMonth),
                caption: text.localized("Next 12 months") + " · " + text.localized("planned")
            ) {
                if let peak = plan.peak { Text(verbatim: text.peak(peak)).font(.subheadline) }
            }
        }

        private func selectedMonth(_ selected: NativeSubscriptionPlanMonth) -> some View {
            NativeChartReadout(
                label: Text.shell("Planned amount"), money: selected.total,
                caption: text.monthTitle(selected.start) + " · " + text.charges(selected.charges.count)
            ) {
                if let largest = selected.largestCharge {
                    Text(verbatim: text.largestCharge(largest)).font(.subheadline)
                }
            }
        }

        /// The label of a selected subscription says Planned amount already; the label at rest does not, so its caption
        /// keeps the word planned (DESIGN.md section 5).
        private func subscriptionReadout(
            _ row: NativeSubscriptionPlanRow, label: LocalizedStringKey, planned: Bool
        ) -> some View {
            let parts = [row.name] + (planned ? [text.localized("planned")] : []) + [text.charges(row.chargeCount)]
            return NativeChartReadout(
                label: Text.shell(label), money: row.total, caption: parts.joined(separator: " · ")
            ) {
                if let share = text.shareOfTotal(row) { Text(verbatim: share).font(.subheadline) }
            }
        }
    }
#endif
