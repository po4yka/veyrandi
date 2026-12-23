#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
        private var costTime: NativeCalendarCostTime? {
            guard cost.isComplete else { return nil }
            return NativeCalendarCostTime(cost: cost, hours: data.hours.costRows, figures: figures)
        }

        private func time(_ row: NativeSubscriptionMonthCostRow) -> (shown: String, spoken: String)? {
            costTime?.rows[row.id]
        }

        private var percents: [EntityID<Subscription>: Int] {
            if let costTime { return costTime.percents }
            return cost.rows.reduce(into: [:]) { result, row in result[row.id] = row.percent }
        }

        private var ranked: [NativeSubscriptionMonthCostRow] { costTime?.order ?? cost.rows }

        private var text: NativePlannedText { .init(locale: locale, hidden: hidden) }
        private var rows: [NativeSubscriptionMonthCostRow] {
            let all = ranked + cost.otherCurrency
            return hidden ? all.sorted { $0.date < $1.date } : all
        }
        private var monthName: String {
            cost.month.displayDate(in: .current)?.formatted(.dateTime.shown(in: locale).month(.wide)) ?? ""
        }

        var body: some View {
            if !rows.isEmpty || !cost.gaps.isEmpty || plan.hasPlottedCharges {
                let numbers = NativePlanNumbers(hidden ? ledger.book?.planning : nil)
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: Localizer(locale: locale)("Subscriptions in \(monthName)"))
                            .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                        OverviewAmount(
                            money: cost.isComplete ? cost.total : nil, prominent: true, time: costTime?.total
                        )
                        .accessibilityIdentifier("native.calendar.cost.total")
                    }
                    .accessibilityElement(children: .combine)
                    if !hidden, !percents.isEmpty {
                        NativeRankShareStrip(percents: ranked.compactMap { percents[$0.id] })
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
                    Text(verbatim: rowDetail(row)).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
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

    struct NativeCalendarCostTime {
        let total: (shown: String, spoken: String)
        let rows: [EntityID<Subscription>: (shown: String, spoken: String)]
        let order: [NativeSubscriptionMonthCostRow]
        let percents: [EntityID<Subscription>: Int]

        init?(
            cost: NativeSubscriptionMonthCost, hours: [EntityID<Subscription>: ExactRational],
            figures: FigureRenderer
        ) {
            let all = cost.rows + cost.otherCurrency
            let sum = cost.rows.reduce(ExactRational?.some(.zero)) { NativeLifeTime.sum($0, hours[$1.id]) }
            let entries =
                [
                    FigureEntry(
                        hours: sum, money: cost.total.map { ExactRational($0.amount) }, as: .cost, estimated: false)
                ]
                + all.map {
                    FigureEntry(
                        hours: hours[$0.id], money: ExactRational($0.amount.amount), as: .cost, estimated: false)
                }
            guard let times = figures.times(entries) else { return nil }
            let plotted = Array(times.dropFirst().prefix(cost.rows.count))
            do {
                let order = try FigureRenderer.order(plotted)
                let shares = try PercentageAllocation.allocate(order.map { plotted[$0].hours }, scale: 0)
                self.order = order.map { cost.rows[$0] }
                percents = Dictionary(
                    zip(self.order.map(\.id), shares?.compactMap { Int($0.canonicalString) } ?? [])
                ) { first, _ in first }
            } catch {
                NativeFailureLog.record("calendar cost time", error)
                return nil
            }
            total = times[0].text
            rows = Dictionary(zip(all.map(\.id), times.dropFirst().map(\.text))) { first, _ in first }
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
                ? figures.text(
                    FigureEntry(
                        hours: hours, money: plan.total.map { ExactRational($0.amount) }, as: .cost, estimated: false))
                : nil
        }

        private var text: NativeSubscriptionPlanText { .init(locale: locale) }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Next 12 months").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    OverviewAmount(money: plan.isComplete ? plan.total : nil, time: forecast)
                        .accessibilityIdentifier("native.calendar.forecast.total")
                    Text(verbatim: text.caption(plan)).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                .accessibilityElement(children: .combine)
                if hidden {
                    Text.shell("Amounts are hidden").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                } else if plan.isComplete {
                    NativeSubscriptionPlanReadout(
                        plan: plan, mode: .month, month: month, subscription: nil, today: today)
                    NativeRadialPlanChart(
                        items: plan.radialMonthItems(text: text), selection: $month, smooth: true,
                        currency: plan.currency, title: text.localized("Planned cost by month"),
                        summary: text.summary(plan, mode: .month))
                } else {
                    Text.shell("Some planned charges have no price. The plot and the total need every price.")
                        .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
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
