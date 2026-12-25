#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeSubscriptionPlanMode: String, CaseIterable, Hashable {
        case month, subscription
    }

    struct NativeSubscriptionPlanText {
        let locale: Locale
        var converted: ((Money) -> (shown: String, spoken: String)?)?

        private var localizer: Localizer { Localizer(locale: locale) }

        func localized(_ value: String.LocalizationValue) -> String { localizer(value) }

        func amount(_ money: Money) -> String { converted?(money)?.shown ?? localizer.money(money) }

        func spokenAmount(_ money: Money) -> String {
            converted?(money)?.spoken ?? OverviewPresentation.spoken(money, estimated: false, locale: locale)
        }

        func charges(_ count: Int) -> String { localizer("\(count) charges") }

        func monthName(_ start: FinancialDate) -> String {
            NativeFinancialDay.display(start)?.formatted(.dateTime.month(.wide).shown(in: locale)) ?? ""
        }

        func monthTitle(_ start: FinancialDate) -> String {
            NativeFinancialDay.display(start)?.formatted(.dateTime.month(.wide).year().shown(in: locale)) ?? ""
        }

        func monthMark(_ start: FinancialDate) -> String {
            let abbreviated = NativeFinancialDay.display(start)?.formatted(
                .dateTime.month(.abbreviated).shown(in: locale))
            return String((abbreviated ?? "").replacingOccurrences(of: ".", with: "").prefix(3))
        }

        func day(_ date: FinancialDate) -> String {
            NativeFinancialDay.display(date)?.formatted(.dateTime.day().month().shown(in: locale)) ?? ""
        }

        func fullDay(_ date: FinancialDate) -> String {
            NativeFinancialDay.display(date)?.formatted(.dateTime.day().month(.wide).year().shown(in: locale)) ?? ""
        }

        func planEnds(_ date: FinancialDate, cancelled: Bool) -> String {
            cancelled
                ? Localizer.endingOnce(localizer("The plan ends on \(fullDay(date))."))
                : Localizer.endingOnce(localizer("Charges are planned until \(fullDay(date))."))
        }

        func range(_ plan: NativeSubscriptionPlan) -> String {
            let style = Date.IntervalFormatStyle(locale: locale, calendar: locale.calendar).month(.wide).year()
            let opening = NativeFinancialDay.display(plan.window.start)
            let closing = NativeFinancialDay.display(plan.window.end)
            return opening.flatMap { first in closing.map { style.format(first..<$0) } } ?? ""
        }

        func caption(_ plan: NativeSubscriptionPlan) -> String {
            [range(plan), localizer("planned"), charges(plan.chargeCount)].joined(separator: " · ")
        }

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

        func summary(_ plan: NativeSubscriptionPlan, mode: NativeSubscriptionPlanMode) -> String {
            guard let total = plan.total else { return "" }
            var parts = [localizer.labeled(localizer("Next 12 months"), spokenAmount(total)), caption(plan)]
            switch mode {
            case .month:
                if let peak = plan.peak { parts.append(self.peak(peak, spoken: true)) }
            case .subscription:
                if let row = plan.largestRow, let share = shareOfTotal(row) {
                    parts.append(
                        localizer.labeled(
                            localizer("Largest"), [row.name, share].listed(in: localizer.locale)))
                }
            }
            return parts.joined(separator: ". ").withSinglePeriods
        }

        func largestCharge(_ charge: NativeSubscriptionCharge) -> String {
            localizer("Largest charge: \(charge.name), \(amount(charge.amount))")
        }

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

    extension NativeSubscriptionPlan {
        var largestRow: NativeSubscriptionPlanRow? { rows.first { $0.chargeCount > 0 } }
    }

    struct NativeSubscriptionPlanReadout: View {
        let plan: NativeSubscriptionPlan
        let mode: NativeSubscriptionPlanMode
        let month: String?
        let subscription: String?
        let today: FinancialDate?
        var whatIf = false
        @Environment(\.locale) private var locale
        @Figures private var figures

        private var text: NativeSubscriptionPlanText { .init(locale: locale, converted: time) }
        private var basis: String { text.localized(whatIf ? "What if" : "planned") }

        private func time(_ money: Money) -> (shown: String, spoken: String)? { time(money, estimated: false) }

        private func time(_ money: Money, estimated: Bool) -> (shown: String, spoken: String)? {
            today.flatMap { figures.text(money, on: $0, as: .cost, estimated: estimated) }
        }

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
                } else if let row = plan.largestRow {
                    subscriptionReadout(row, label: "Largest", planned: true)
                } else {
                    monthAtRest
                }
            }
        }

        private var monthAtRest: some View {
            NativeChartReadout(
                label: Text.shell("Average a month"), money: OverviewPresentation.money(plan.averageMonth),
                estimated: OverviewPresentation.wasRounded(plan.averageMonth),
                time: OverviewPresentation.money(plan.averageMonth).flatMap {
                    time($0, estimated: OverviewPresentation.wasRounded(plan.averageMonth))
                },
                caption: text.localized("Next 12 months") + " · " + basis
            ) {
                line(plan.peak.map { text.peak($0) })
            }
        }

        private func selectedMonth(_ selected: NativeSubscriptionPlanMonth) -> some View {
            NativeChartReadout(
                label: Text.shell("Planned amount"), money: selected.total, time: time(selected.total),
                caption: ([text.monthTitle(selected.start)] + (whatIf ? [basis] : [])
                    + [text.charges(selected.charges.count)]).joined(separator: " · ")
            ) {
                line(selected.largestCharge.map(text.largestCharge))
            }
        }

        private func subscriptionReadout(
            _ row: NativeSubscriptionPlanRow, label: LocalizedStringKey, planned: Bool
        ) -> some View {
            let parts = [row.name] + (planned || whatIf ? [basis] : []) + [text.charges(row.chargeCount)]
            return NativeChartReadout(
                label: Text.shell(label), money: row.total, time: time(row.total),
                caption: parts.joined(separator: " · ")
            ) {
                line(text.shareOfTotal(row))
            }
        }

        private func line(_ words: String?) -> some View {
            Text(verbatim: words ?? " ").font(Font.allo(.subheadline)).accessibilityHidden(words == nil)
        }
    }
#endif
