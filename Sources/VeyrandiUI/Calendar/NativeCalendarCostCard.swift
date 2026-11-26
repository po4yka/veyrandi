#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRankShareStrip: View {
        let percents: [Int]
        @Environment(\.nativePalette) private var palette

        var body: some View {
            let colors = OverviewColors(palette: palette)
            GeometryReader { geometry in
                let gaps = NativeChartStyle.segmentGap * CGFloat(max(percents.count - 1, 0))
                HStack(spacing: NativeChartStyle.segmentGap) {
                    ForEach(Array(percents.enumerated()), id: \.offset) { index, percent in
                        Rectangle().fill(index == 0 ? colors.ink : colors.neutral)
                            .frame(width: max(0, (geometry.size.width - gaps) * CGFloat(percent) / 100))
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 10)
            .accessibilityHidden(true)
            .accessibilityIdentifier("native.calendar.cost.strip")
        }
    }

    struct NativeCalendarCostCard: View {
        let cost: NativeSubscriptionMonthCost
        let plan: NativeSubscriptionPlan
        let open: (EntityID<Subscription>) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var text: NativePlannedText { .init(locale: locale, hidden: hidden) }
        private var rows: [NativeSubscriptionMonthCostRow] {
            let all = cost.rows + cost.otherCurrency
            return hidden ? all.sorted { $0.date < $1.date } : all
        }
        private var monthName: String {
            cost.month.displayDate(in: .current)?.formatted(.dateTime.locale(locale).month(.wide)) ?? ""
        }

        var body: some View {
            if !rows.isEmpty || !cost.gaps.isEmpty || plan.hasPlottedCharges {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: Localizer(locale: locale)("Subscriptions in \(monthName)"))
                            .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                        OverviewAmount(money: cost.isComplete ? cost.total : nil, prominent: true)
                            .accessibilityIdentifier("native.calendar.cost.total")
                    }
                    .accessibilityElement(children: .combine)
                    if !hidden, cost.rows.contains(where: { $0.percent != nil }) {
                        NativeRankShareStrip(percents: cost.rows.compactMap(\.percent))
                    }
                    ForEach(rows) { row in
                        Button {
                            open(row.subscriptionID)
                        } label: {
                            rowLabel(row)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("native.calendar.cost.row.\(row.subscriptionID.rawValue.uuidString)")
                    }
                    ForEach(cost.gaps, id: \.self) { gap in
                        NativePlannedAmountRow {
                            Text(verbatim: hidden ? Localizer(locale: locale)("Subscription") : gap.name)
                        } amount: {
                            Text.shell("No price").foregroundStyle(Lumen.secondaryInk)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if plan.hasPlottedCharges { NativeCalendarForecast(plan: plan) }
                }
            }
        }

        private func rowLabel(_ row: NativeSubscriptionMonthCostRow) -> some View {
            NativePlannedAmountRow {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: hidden ? Localizer(locale: locale)("Subscription") : row.name)
                    Text(verbatim: rowDetail(row)).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                }
            } amount: {
                OverviewAmount(money: row.amount)
            }
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }

        private func rowDetail(_ row: NativeSubscriptionMonthCostRow) -> String {
            let date = text.shortDate(row.date)
            guard !hidden, let percent = row.percent else { return date }
            return "\(date) · \(percent.formatted(.percent.locale(locale)))"
        }
    }

    private struct NativeCalendarForecast: View {
        let plan: NativeSubscriptionPlan
        @State private var month: String?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var text: NativeSubscriptionPlanText { .init(locale: locale) }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Next 12 months").font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                    OverviewAmount(money: plan.isComplete ? plan.total : nil)
                        .accessibilityIdentifier("native.calendar.forecast.total")
                    Text(verbatim: text.caption(plan)).font(.caption).foregroundStyle(Lumen.secondaryInk)
                }
                .accessibilityElement(children: .combine)
                if hidden {
                    Text.shell("Amounts are hidden").font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                } else if plan.isComplete {
                    NativeSubscriptionPlanReadout(plan: plan, mode: .month, month: month, subscription: nil)
                    NativeRadialPlanChart(
                        items: plan.radialMonthItems(text: text), selection: $month, smooth: true,
                        currency: plan.currency, title: text.localized("Planned cost by month"),
                        summary: text.summary(plan, mode: .month))
                } else {
                    Text.shell("Some planned charges have no price. The plot and the total need every price.")
                        .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.calendar.forecast")
        }
    }

    extension NativeSubscriptionPlan {
        func radialMonthItems(text: NativeSubscriptionPlanText) -> [NativeRadialPlanItem] {
            months.map { month in
                .init(
                    id: month.id, value: OverviewPresentation.geometry(month.total),
                    mark: .month(text.monthMark(month.start)), name: text.monthTitle(month.start),
                    accessibilityLabel: text.monthLabel(month), spoken: text.spokenAmount(month.total))
            }
        }
    }
#endif
