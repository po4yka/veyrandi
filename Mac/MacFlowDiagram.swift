import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCashSeries {
    let period: FinancialDateRange
    let days: [NativeOverviewDay]
    let categories: [NativeOverviewCategory]
    let income: ExactQuantity?
    let incomeEvents: [EntityID<LedgerEvent>]
    let average: ExactQuantity?
    let difference: ExactQuantity?
    let estimates: NativeAnalyticsEstimate

    init(_ report: MacReport) {
        period = report.snapshot.query.period
        days = report.snapshot.days
        categories = report.categories
        let source = report.snapshot.report.value
        let totals = source?.flowTotalsComplete == true ? source?.totals : nil
        income = totals?.income
        difference = totals?.savings
        average = totals?.averageDailySpending
        incomeEvents = source?.rows.filter(\.income).map(\.event.id) ?? []
        estimates = .init(
            income: report.incomeEstimated, expense: report.spendingEstimated,
            difference: report.incomeEstimated || report.spendingEstimated)
    }

    init(_ report: NativeAnalyticsReport) {
        period = report.covered
        days = report.days
        categories = NativeOverviewProjection.chartCategoriesIfAvailable(report.categories) ?? report.categories
        income = report.income
        difference = report.difference
        average = report.averageDailySpending
        incomeEvents = report.incomeEvents
        estimates = report.estimate
    }

    var events: [EntityID<LedgerEvent>] { days.flatMap(\.eventIDs) }
}

struct MacFlowDiagram: View {
    let series: MacCashSeries
    let showRecords: MacShowRecords
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.colorScheme) private var scheme
    private var ink: Color { Color("ShellChartInk", bundle: .presentation) }
    private var neutral: Color { Color("ShellChartNeutral", bundle: .presentation) }
    private var groups: [NativeOverviewCategory] { series.categories }
    private var flow: OverviewChartGeometry.Flow? {
        guard !hidden, groups.allSatisfy(\.complete) else { return nil }
        return OverviewChartGeometry.flow(
            income: series.income, expenses: groups.map(\.amount), difference: series.difference)
    }

    var body: some View {
        if hidden {
            HStack(spacing: 32) {
                Capsule().frame(width: 12).frame(maxWidth: .infinity)
                VStack(spacing: 8) {
                    ForEach(0..<max(2, groups.count + 1), id: \.self) { _ in Capsule().frame(width: 12) }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }.foregroundStyle(ink.opacity(scheme == .dark ? 0.14 : 0.08))
                .frame(height: 200).accessibilityElement(children: .ignore).accessibilityLabel("Amounts hidden")
        } else if series.events.isEmpty {
            Text("No transactions").foregroundStyle(.secondary)
        } else if let flow, !textSize.isAccessibilitySize {
            ViewThatFits(in: .horizontal) {
                diagram(flow)
                list
            }
        } else {
            list
        }
    }

    private func diagram(_ flow: OverviewChartGeometry.Flow) -> some View {
        HStack(spacing: 0) {
            VStack(alignment: .trailing, spacing: 12) { source }
                .padding(.trailing, 8).fixedSize()
            GeometryReader { proxy in
                VStack(spacing: 0) {
                    Capsule().fill(Lumen.income).frame(height: proxy.size.height * flow.incomeShare)
                    Capsule().fill(ink).frame(height: proxy.size.height * flow.shortfallShare)
                }
            }.frame(width: 12)
                .anchorPreference(key: NativeOverviewFlowAnchors.self, value: .bounds) { [0: $0] }
                .accessibilityHidden(true)
            Spacer(minLength: 64)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(flow.targetShares.indices, id: \.self) { index in
                    HStack(spacing: 8) {
                        Capsule().fill(color(index)).frame(width: 12, height: max(8, 200 * flow.targetShares[index]))
                            .anchorPreference(key: NativeOverviewFlowAnchors.self, value: .bounds) { [index + 1: $0] }
                            .accessibilityHidden(true)
                        target(index)
                    }
                }
            }.fixedSize()
        }
        .fixedSize(horizontal: false, vertical: true)
        .backgroundPreferenceValue(NativeOverviewFlowAnchors.self) { anchors in
            NativeOverviewFlowBands(
                anchors: anchors, weights: flow.targetShares, source: Lumen.income,
                incomeShare: flow.incomeShare, shortfall: ink, targets: flow.targetShares.indices.map(color))
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 8) {
            source
            ForEach(groups.indices, id: \.self) { index in target(index) }
            if series.difference?.value.isNegative == false { target(groups.count) }
        }
    }

    private func color(_ index: Int) -> Color {
        index < groups.count ? Lumen.category(groups[index].color) : neutral
    }

    @ViewBuilder private var source: some View {
        Button {
            showRecords(series.incomeEvents, name: Text("Income"), period: series.period)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text("Income").foregroundStyle(Lumen.income)
                LumenMoneyText(
                    money: series.income?.quantizedMoney?.money, size: .row, estimated: series.estimates.income)
            }.accessibilityElement(children: .combine)
        }.buttonStyle(.plain).disabled(series.incomeEvents.isEmpty)
        if let difference = series.difference, difference.value.isNegative {
            VStack(alignment: .leading, spacing: 4) {
                Text("Shortfall")
                LumenMoneyText(
                    money: difference.quantizedMoney?.money.negated(), size: .row,
                    estimated: series.estimates.difference)
            }.accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder private func target(_ index: Int) -> some View {
        if index < groups.count {
            let group = groups[index]
            Button {
                showRecords(group.eventIDs, name: group.macName, period: series.period)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    MacAnalyticsCategoryName(group: group)
                    LumenMoneyText(
                        money: group.complete ? group.amount.quantizedMoney?.money : nil, size: .row,
                        estimated: group.isEstimated)
                }.accessibilityElement(children: .combine)
            }.buttonStyle(.plain).disabled(group.eventIDs.isEmpty)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Text("Difference")
                LumenMoneyText(
                    money: series.difference?.quantizedMoney?.money, size: .row, estimated: series.estimates.difference)
            }.accessibilityElement(children: .combine)
        }
    }
}
