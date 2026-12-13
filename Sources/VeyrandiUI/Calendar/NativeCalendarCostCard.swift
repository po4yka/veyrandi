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
        let data: NativePlannedCalendarData
        @Environment(NativeLedgerSession.self) private var ledger
        let open: (EntityID<Subscription>) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        private var cost: NativeSubscriptionMonthCost { data.cost }
        private var plan: NativeSubscriptionPlan { data.plan }
        private var times: [(shown: String, spoken: String)]? {
            guard cost.isComplete else { return nil }
            let total = FigureEntry(
                hours: data.hours.costTotal, money: cost.total.map { ExactRational($0.amount) }, as: .cost)
            return figures.texts([total] + cost.rows.map(figure))
        }

        private func figure(_ row: NativeSubscriptionMonthCostRow) -> FigureEntry {
            FigureEntry(row.amount, on: min(row.date, data.today), as: .cost)
        }

        private func time(_ row: NativeSubscriptionMonthCostRow) -> (shown: String, spoken: String)? {
            if let index = cost.rows.firstIndex(where: { $0.id == row.id }) { return times.map { $0[index + 1] } }
            return figures.text(figure(row))
        }

        private var percents: [EntityID<Subscription>: Int] {
            if times != nil { return data.hours.costShares ?? [:] }
            return cost.rows.reduce(into: [:]) { result, row in result[row.id] = row.percent }
        }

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
                let numbers = NativePlanNumbers(hidden ? ledger.book?.planning : nil)
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: Localizer(locale: locale)("Subscriptions in \(monthName)"))
                            .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                        OverviewAmount(money: cost.isComplete ? cost.total : nil, prominent: true, time: times?.first)
                            .accessibilityIdentifier("native.calendar.cost.total")
                    }
                    .accessibilityElement(children: .combine)
                    if !hidden, !percents.isEmpty {
                        NativeRankShareStrip(percents: cost.rows.compactMap { percents[$0.id] })
                    }
                    ForEach(rows) { row in
                        Button {
                            open(row.subscriptionID)
                        } label: {
                            rowLabel(row, numbers: numbers)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("native.calendar.cost.row.\(row.subscriptionID.rawValue.uuidString)")
                    }
                    ForEach(cost.gaps, id: \.self) { gap in
                        NativePlannedAmountRow {
                            Text(verbatim: hidden ? numbers.subscription(gap.subscriptionID, locale: locale) : gap.name)
                        } amount: {
                            Text.shell("No price").foregroundStyle(Lumen.secondaryInk)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if plan.hasPlottedCharges {
                        NativeCalendarForecast(plan: plan, hours: data.hours.forecast, today: data.today)
                    }
                }
            }
        }

        private func rowLabel(_ row: NativeSubscriptionMonthCostRow, numbers: NativePlanNumbers) -> some View {
            NativePlannedAmountRow {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: hidden ? numbers.subscription(row.subscriptionID, locale: locale) : row.name)
                    Text(verbatim: rowDetail(row)).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                }
            } amount: {
                OverviewAmount(money: row.amount, time: time(row))
            }
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }

        private func rowDetail(_ row: NativeSubscriptionMonthCostRow) -> String {
            let date = text.shortDate(row.date)
            guard !hidden, let percent = percents[row.id] else { return date }
            return "\(date) · \(percent.formatted(.percent.locale(locale)))"
        }
    }

    private struct NativeCalendarForecast: View {
        let plan: NativeSubscriptionPlan
        let hours: ExactRational?
        let today: FinancialDate
        @State private var month: String?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        private var forecast: (shown: String, spoken: String)? {
            plan.isComplete
                ? figures.text(FigureEntry(hours: hours, money: plan.total.map { ExactRational($0.amount) }, as: .cost))
                : nil
        }

        private var text: NativeSubscriptionPlanText { .init(locale: locale) }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Next 12 months").font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                    OverviewAmount(money: plan.isComplete ? plan.total : nil, time: forecast)
                        .accessibilityIdentifier("native.calendar.forecast.total")
                    Text(verbatim: text.caption(plan)).font(.caption).foregroundStyle(Lumen.secondaryInk)
                }
                .accessibilityElement(children: .combine)
                if hidden {
                    Text.shell("Amounts are hidden").font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                } else if plan.isComplete {
                    NativeSubscriptionPlanReadout(
                        plan: plan, mode: .month, month: month, subscription: nil, today: today)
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
