import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCashFlow: View {
    let report: MacReport
    let ledger: MacLedger
    let showRecords: ([EntityID<LedgerEvent>]) -> Void
    @Environment(\.amountsHidden) private var hidden
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cash flow").font(.body.weight(.medium))
            if report.future {
                Text("This month hasn’t started yet.").foregroundStyle(.secondary)
            } else if !hidden && report.snapshot.days.allSatisfy({ $0.eventIDs.isEmpty }) {
                Text("No records this month").foregroundStyle(.secondary)
            } else {
                if report.snapshot.report.value?.flowTotalsComplete != true {
                    Text("Some exchange rates are missing.").foregroundStyle(.secondary)
                }
                MacDifferenceSummary(report: report, showRecords: showRecords)
                if !hidden && report.sparse {
                    DisclosureGroup("Daily activity") {
                        MacCashChart(series: MacCashSeries(report), showRecords: showRecords, ledger: ledger)
                    }
                } else {
                    MacCashChart(series: MacCashSeries(report), showRecords: showRecords, ledger: ledger)
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading).macVeil()
    }
}

struct MacCashChart: View {
    let series: MacCashSeries
    let showRecords: ([EntityID<LedgerEvent>]) -> Void
    @Environment(\.amountsHidden) private var hidden
    let ledger: MacLedger
    private var flow: Bool { ledger.chartMode.wrappedValue }
    @State private var selected: FinancialDate?
    @State private var hover: FinancialDate?
    @State private var rows = false
    private var days: [NativeOverviewDay] { series.days }
    private var focus: NativeOverviewDay? { days.first { $0.date == (hover ?? selected) } }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            controls
            if ledger.dashboardFailed {
                Button("Reload Overview settings") { Task { await ledger.loadDashboard() } }
            }
            if rows && !hidden {
                dayTable
            } else if flow {
                MacFlowDiagram(series: series, showRecords: showRecords)
            } else {
                if !hidden {
                    if let focus {
                        dayRow(focus)
                    } else {
                        LabeledContent("Daily average") {
                            LumenMoneyText(
                                money: series.average?.quantizedMoney?.money, size: .row,
                                estimated: series.estimates.expense
                                    || series.average?.quantizedMoney?.quantization.wasRounded == true)
                        }.frame(minHeight: 28)
                    }
                }
                MacDailyColumns(series: series, selected: $selected, hover: $hover)
                if selected != nil && !hidden {
                    Button("Clear selection") {
                        selected = nil; hover = nil
                    }
                }
            }
        }
        .onChange(of: days) { clear() }
        .onChange(of: hidden) {
            clear(); rows = false
        }
        .onChange(of: flow) {
            clear(); rows = false
        }
        .onChange(of: rows) { clear() }
    }

    private func clear() { selected = nil; hover = nil }

    private var controls: some View {
        HStack {
            Picker("Display", selection: ledger.chartMode) {
                Text("Flow").tag(true)
                Text("Over time").tag(false)
            }.pickerStyle(.segmented).labelsHidden().fixedSize().disabled(
                ledger.dashboard == nil || !ledger.canSave)
            Spacer()
            if !hidden {
                let title: LocalizedStringKey = rows ? "Chart" : "Table"
                Button(title, systemImage: rows ? "chart.bar" : "tablecells") {
                    rows.toggle()
                }.labelStyle(.iconOnly)
            }
        }
    }

    private var dayTable: some View {
        VStack(spacing: 4) {
            ForEach(days.filter { !$0.eventIDs.isEmpty }, id: \.date) { day in dayRow(day) }
            if days.allSatisfy({ $0.eventIDs.isEmpty }) { Text("No transactions") }
        }
    }

    private func dayRow(_ day: NativeOverviewDay) -> some View {
        Button {
            showRecords(day.eventIDs)
        } label: {
            HStack {
                MacFinancialDateText(day: day.date)
                Spacer()
                VStack(alignment: .trailing) {
                    Text("Income").foregroundStyle(.secondary)
                    LumenMoneyText(
                        money: day.complete ? day.income.quantizedMoney?.money : nil,
                        size: .row, estimated: day.incomeEstimated)
                }
                VStack(alignment: .trailing) {
                    Text("Spending").foregroundStyle(.secondary)
                    LumenMoneyText(
                        money: day.complete ? day.netSpending.quantizedMoney?.money : nil,
                        size: .row, estimated: day.expenseEstimated)
                }
                Image(systemName: "chevron.forward")
            }.frame(minHeight: 28).contentShape(.rect)
        }.buttonStyle(.plain).disabled(day.eventIDs.isEmpty)
    }
}

struct MacCashSummary: View {
    let report: MacReport

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 24) { figures }
            VStack(alignment: .leading, spacing: 8) { figures }
        }
    }

    @ViewBuilder private var figures: some View {
        figure("Difference", report.difference, estimated: report.incomeEstimated || report.spendingEstimated)
            .accessibilityIdentifier("flowDifference")
        figure("Income", report.income, estimated: report.incomeEstimated)
        figure("Spending", report.spending, estimated: report.spendingEstimated)
    }

    private func figure(_ title: LocalizedStringKey, _ amount: Money?, estimated: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).foregroundStyle(.secondary)
            LumenMoneyText(money: amount, currency: report.request.currency, estimated: estimated)
        }.fixedSize()
    }
}
