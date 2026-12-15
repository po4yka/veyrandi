import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCapitalTrend: View {
    let capital: NativeOverviewCapital
    let display: MacDisplay
    @Environment(\.amountsHidden) private var hidden
    @State private var selected: FinancialDate?
    @State private var hover: FinancialDate?
    @State private var range = NativeNetWorthHistory.Range.all
    @State private var showingHistory = false

    private var history: NativeNetWorthHistory {
        NativeNetWorthHistory(points: capital.monthly, today: capital.asOf)
    }

    var body: some View {
        let data = history
        let rows = data.form == .line ? data.chartRows(in: range) : data.comparison
        let point = hidden ? nil : rows.first { $0.date == (hover ?? selected) && $0.isComplete }
        MacBlock("Net worth") {
            HStack {
                MacFinancialDateText(day: point?.date ?? capital.asOf).foregroundStyle(.secondary)
                Spacer()
                if !hidden && !data.rows.isEmpty {
                    Button("Net worth history", systemImage: "tablecells") { showingHistory = true }
                        .labelStyle(.iconOnly).accessibilityIdentifier("capitalHistory")
                }
            }
            LumenMoneyText(
                money: point == nil ? capital.netWorth : point?.netWorth,
                estimated: point?.estimates.netWorth ?? capital.estimates.netWorth
            ).accessibilityIdentifier("netWorth")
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
                    selected = selected == rows[0].date ? nil : rows[0].date
                } label: {
                    let other = selected == rows[0].date ? rows[1] : rows[0]
                    HStack {
                        MacFinancialDateText(day: other.date)
                        Spacer()
                        LumenMoneyText(money: other.netWorth, size: .row, estimated: other.estimates.netWorth)
                    }
                }.buttonStyle(.plain)
            }
            if !hidden { controls(data, point: point) }
        }
        .onChange(of: range) {
            hover = nil
            if !rows.contains(where: { $0.date == selected }) { selected = nil }
        }
        .onChange(of: hidden) {
            clear(); showingHistory = false
        }
        .onChange(of: data) { clear() }
        .sheet(isPresented: $showingHistory) {
            MacCapitalHistory(history: data, selection: selected) { date in
                if !rows.contains(where: { $0.date == date }) { range = .all }
                selected = date
                hover = nil
            }.modifier(MacSheetPrivacy())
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
        if data.hasGap(in: range) {
            Text("A missing snapshot breaks the line. No change is inferred across it.")
                .font(.subheadline).foregroundStyle(.secondary)
        }
        if data.offersRecentRange || selected != nil {
            HStack {
                if data.offersRecentRange {
                    Picker("Period", selection: $range) {
                        Text("Recent").tag(NativeNetWorthHistory.Range.recent)
                        Text("All time").tag(NativeNetWorthHistory.Range.all)
                    }.pickerStyle(.segmented).labelsHidden()
                }
                if selected != nil {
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
                selected = complete[next].date
            }
        }
    }

    private func clear() {
        selected = nil
        hover = nil
    }

    private func plot(_ rows: [NativeNetWorthHistory.Row], selectedDate: FinancialDate?) -> some View {
        let palette = display.appearance?.value.palette ?? .slate
        let prefix = ShellTint.assetName(for: palette).replacingOccurrences(of: "Tint", with: "")
        return LumenHemMark(
            snapshots: hidden ? Array(repeating: nil, count: 12) : rows.map(LumenHemSnapshot.init),
            tint: display.tint, ink: Color(prefix + "ChartInk", bundle: .presentation),
            neutral: Color(prefix + "ChartNeutral", bundle: .presentation),
            selection: rows.firstIndex { $0.date == selectedDate }, hidden: hidden,
            hover: { index in hover = index.map { rows[$0].date } },
            select: { index in
                let day = rows[index].date
                selected = day == selected ? nil : day
                hover = nil
            }
        ).frame(height: 88)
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
            Text("Net worth history").font(.body.weight(.medium))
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
