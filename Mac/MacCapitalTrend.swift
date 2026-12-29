import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCapitalTrend: View {
    let capital: NativeOverviewCapital
    let display: MacDisplay
    @Environment(\.amountsHidden) private var hidden
    @Bindable var chart: MacCapitalSelection
    @State private var hover: FinancialDate?

    private var history: NativeNetWorthHistory {
        NativeNetWorthHistory(points: capital.monthly, today: capital.asOf)
    }

    var body: some View {
        let data = history
        let rows = data.form == .line ? data.chartRows(in: chart.range) : data.comparison
        let point = hidden ? nil : rows.first { $0.date == (hover ?? chart.chartDate) && $0.isComplete }
        MacBlock("Net worth") {
            HStack {
                MacFinancialDateText(day: point?.date ?? capital.asOf).foregroundStyle(.secondary)
                Spacer()
                if !hidden && !data.rows.isEmpty {
                    Button("Net worth history", systemImage: "tablecells") { chart.insight = .history }
                        .labelStyle(.iconOnly).accessibilityIdentifier("capitalHistory")
                }
            }
            hero(point).accessibilityIdentifier("netWorth")
            if hidden || data.form == .line {
                plot(rows, selectedDate: point?.date)
                    .accessibilityRepresentation {
                        if !hidden, let spoken = point ?? rows.last(where: \.isComplete) {
                            readout(spoken, rows: rows)
                        }
                    }
                if !hidden, let point {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 16) { sides(point) }
                        VStack(alignment: .leading, spacing: 8) { sides(point) }
                    }
                }
            } else if rows.count == 2 {
                Button {
                    chart.chartDate = chart.chartDate == rows[0].date ? nil : rows[0].date
                } label: {
                    let other = chart.chartDate == rows[0].date ? rows[1] : rows[0]
                    HStack {
                        MacFinancialDateText(day: other.date)
                        Spacer()
                        LumenMoneyText(money: other.netWorth, size: .row, estimated: other.estimates.netWorth)
                    }
                }.buttonStyle(.plain)
            }
            if !hidden { controls(data, point: point) }
        }
        .onChange(of: chart.range) {
            hover = nil
            if !rows.contains(where: { $0.date == chart.chartDate }) { chart.chartDate = nil }
        }
        .onChange(of: hidden) { clear() }
        .onChange(of: data) { clear() }
        .onChange(of: chart.insight) { hover = nil }
    }

    @ViewBuilder private func hero(_ point: NativeNetWorthHistory.Row?) -> some View {
        if let point {
            LumenMoneyText(money: point.netWorth, estimated: point.estimates.netWorth)
        } else {
            MacKnownAmount(
                total: capital.netWorth, estimated: capital.estimates.netWorth,
                known: capital.partial?.netWorth, knownEstimated: capital.partial?.estimates.netWorth == true)
        }
    }

    @ViewBuilder private func controls(_ data: NativeNetWorthHistory, point: NativeNetWorthHistory.Row?) -> some View {
        if let change = point == nil ? capital.monthChange : point?.change {
            HStack {
                Text("Change")
                Spacer()
                LumenMoneyText(
                    money: change, size: .row, signed: true,
                    estimated: point?.changeEstimated ?? capital.changeEstimated)
            }
        }
        if point == nil, capital.comparisonGap == .future {
            Text("This month hasn’t started yet.").foregroundStyle(.secondary)
        } else if point == nil, capital.monthChange == nil, let summary = data.summary(in: chart.range),
            let range = FinancialDateRange.ifValid(start: summary.first, end: summary.last)
        {
            MacPeriodText(period: range).foregroundStyle(.secondary).accessibilityIdentifier("netWorthDates")
        } else if point == nil && capital.valuationChange == nil && capital.monthChange != nil {
            Text("The valuation change can’t be separated from cash flow.").foregroundStyle(.secondary)
        }
        if data.hasGap(in: chart.range) {
            Text("A missing snapshot breaks the line. No change is inferred across it.")
                .font(Font.allo(.subheadline)).foregroundStyle(.secondary)
        }
        if data.offersRecentRange || chart.chartDate != nil {
            HStack {
                if data.offersRecentRange {
                    Picker("Period", selection: $chart.range) {
                        Text("Recent").tag(NativeNetWorthHistory.Range.recent)
                        Text("All time").tag(NativeNetWorthHistory.Range.all)
                    }.pickerStyle(.segmented).labelsHidden()
                }
                if chart.chartDate != nil {
                    Button("Clear selection") { clear() }
                }
            }
        }
    }

    @ViewBuilder private func sides(_ row: NativeNetWorthHistory.Row) -> some View {
        HStack {
            Text("Assets").foregroundStyle(.secondary)
            LumenMoneyText(money: row.assets, size: .row, estimated: row.estimates.assets)
        }
        HStack {
            Text("Liabilities").foregroundStyle(.secondary)
            LumenMoneyText(money: row.liabilities, size: .row, estimated: row.estimates.liabilities)
        }
    }

    private func readout(_ row: NativeNetWorthHistory.Row, rows: [NativeNetWorthHistory.Row]) -> some View {
        HStack {
            Text("Net worth history")
            MacFinancialDateText(day: row.date)
            LumenMoneyText(money: row.netWorth, size: .row, estimated: row.estimates.netWorth)
            sides(row)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAdjustableAction { direction in
            let complete = rows.filter(\.isComplete)
            guard let index = complete.firstIndex(of: row) else { return }
            let next = direction == .increment ? index + 1 : index - 1
            if complete.indices.contains(next) {
                hover = nil
                chart.chartDate = complete[next].date
            }
        }
    }

    private func clear() {
        chart.chartDate = nil
        hover = nil
    }

    private func plot(_ rows: [NativeNetWorthHistory.Row], selectedDate: FinancialDate?) -> some View {
        let palette = display.appearance?.value.palette ?? .slate
        let prefix = ShellTint.assetName(for: palette).replacingOccurrences(of: "Tint", with: "")
        return LumenHemMark(
            snapshots: hidden ? Array(repeating: nil, count: 12) : rows.map(LumenHemSnapshot.init),
            tint: display.mark, ink: Color(prefix + "ChartInk", bundle: .presentation),
            neutral: Color(prefix + "ChartNeutral", bundle: .presentation),
            selection: rows.firstIndex { $0.date == selectedDate }, hidden: hidden,
            hover: { index in hover = index.map { rows[$0].date } },
            select: { index in
                let day = rows[index].date
                chart.chartDate = day == chart.chartDate ? nil : day
                hover = nil
            }
        ).frame(height: 88)
    }

}

struct MacCapitalInsight: View {
    let insight: MacCapitalSelection.Insight
    let chart: MacCapitalSelection
    let report: MacReport
    let read: FinancialEngineRead

    var body: some View {
        let capital = report.snapshot.capital
        switch insight {
        case .growth:
            MacCapitalGrowth(read: read, request: report.request, initial: capital.netWorth)
        case .assets, .liabilities:
            MacPositionList(capital: capital, liabilities: insight == .liabilities)
        case .history:
            let history = NativeNetWorthHistory(points: capital.monthly, today: capital.asOf)
            MacCapitalHistory(history: history, selection: chart.chartDate) { date in
                if !history.chartRows(in: chart.range).contains(where: { $0.date == date }) { chart.range = .all }
                chart.chartDate = date
            }
        }
    }
}

private struct MacCapitalHistory: View {
    let history: NativeNetWorthHistory
    @State var selection: FinancialDate?
    let show: (FinancialDate) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.amountsHidden) private var hidden

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Net worth history").font(Font.allo(.body, weight: .medium))
            Table(hidden ? [] : Array(history.rows.reversed()), selection: $selection) {
                TableColumn("Date") { row in MacFinancialDateText(day: row.date) }
                TableColumn("Assets") { row in
                    LumenMoneyText(money: row.assets, size: .row, estimated: row.estimates.assets)
                }
                TableColumn("Liabilities") { row in
                    LumenMoneyText(money: row.liabilities, size: .row, estimated: row.estimates.liabilities)
                }
                TableColumn("Net worth") { row in
                    LumenMoneyText(money: row.netWorth, size: .row, estimated: row.estimates.netWorth)
                        .accessibilityIdentifier("snapshotNetWorth")
                }
                TableColumn("Change") { row in
                    LumenMoneyText(money: row.change, size: .row, signed: true, estimated: row.changeEstimated)
                }
            }
            HStack {
                Spacer()
                Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Show on chart") {
                    if let selection {
                        show(selection)
                        dismiss()
                    }
                }.keyboardShortcut(.defaultAction)
                    .disabled(hidden || !history.rows.contains { $0.date == selection && $0.isComplete })
            }
        }.padding().frame(minWidth: 660, idealWidth: 810, minHeight: 320, idealHeight: 450)
    }
}
