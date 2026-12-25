import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacAnalyticsBreakdown: View {
    @Environment(\.locale) private var locale
    let ledger: MacLedger
    let result: NativeAnalyticsResult
    @Binding var selection: MacAnalyticsSelection.Page
    let showRecords: MacShowRecords
    private var report: NativeAnalyticsReport { result.report }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                picker.pickerStyle(.segmented).fixedSize()
                picker.pickerStyle(.menu)
            }
            switch selection {
            case .periods:
                MacCashChart(series: MacCashSeries(report), showRecords: showRecords, ledger: ledger)
                periods
            case .categories: readable { categories }
            case .accounts: readable { accounts }
            case .weeks: readable { weeks }
            case .places: readable { places }
            }
        }.macCard()
    }

    private var picker: some View {
        Picker("Report", selection: $selection) {
            ForEach(MacAnalyticsSelection.Page.allCases, id: \.self) { item in
                Text(item.title).tag(item)
            }
        }.labelsHidden()
    }

    @ViewBuilder private var periods: some View {
        if report.rows.allSatisfy({ $0.events.isEmpty }) {
            Text("No records in this period").foregroundStyle(.secondary)
        } else {
            ScrollView(.horizontal) {
                Grid(alignment: .trailing, horizontalSpacing: 24, verticalSpacing: 12) {
                    GridRow {
                        Text("Period").gridColumnAlignment(.leading)
                        Text("Income")
                        Text("Spent")
                        Text("Difference")
                    }.foregroundStyle(.secondary)
                    ForEach(report.rows, id: \.period) { row in
                        GridRow {
                            Button {
                                showRecords(row.events, period: row.period)
                            } label: {
                                MacPeriodText(period: row.period)
                            }
                            .disabled(row.events.isEmpty).buttonStyle(.link)
                            money(row.income, row.estimate.income)
                            money(row.expense, row.estimate.expense)
                            money(row.difference, row.estimate.difference, signed: true)
                        }.accessibilityElement(children: .combine)
                    }
                }.fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    @ViewBuilder private var categories: some View {
        if report.categories.isEmpty { empty }
        ForEach(report.categories.indices, id: \.self) { index in
            let item = report.categories[index]
            Button {
                showRecords(item.eventIDs, name: item.macName, period: report.covered)
            } label: {
                HStack {
                    Circle().fill(Lumen.category(item.color)).frame(width: 8, height: 8).accessibilityHidden(true)
                    MacAnalyticsCategoryName(group: item)
                    Spacer()
                    if report.expense != nil, let percent = item.percent {
                        Text(percent.decimalValue / 100, format: .percent.precision(.fractionLength(0...2)))
                            .foregroundStyle(.secondary).monospacedDigit()
                    }
                    money(item.complete ? item.amount : nil, item.isEstimated)
                }.contentShape(.rect)
            }.buttonStyle(.plain).disabled(item.eventIDs.isEmpty)
        }
    }

    @ViewBuilder private var accounts: some View {
        if report.accounts.isEmpty { empty }
        ForEach(report.accounts, id: \.accountID) { row in
            Button {
                showRecords(row.events, name: Text(verbatim: row.name), period: report.covered)
            } label: {
                HStack {
                    Text(verbatim: row.name)
                    Spacer()
                    money(row.expense, row.isEstimated)
                }.contentShape(.rect)
            }.buttonStyle(.plain).disabled(row.events.isEmpty)
        }
    }

    @ViewBuilder private var weeks: some View {
        if let comparison = report.comparison {
            LabeledContent {
                money(comparison.firstTotal, comparison.estimates.previous)
            } label: {
                MacPeriodText(period: comparison.first)
            }
            LabeledContent {
                money(comparison.secondTotal, comparison.estimates.current)
            } label: {
                MacPeriodText(period: comparison.second)
            }
            LabeledContent("Change in spending") {
                money(comparison.change, comparison.estimates.change, signed: true)
            }
            Divider()
            ForEach(comparison.contributions.indices, id: \.self) { index in
                let item = comparison.contributions[index]
                Button {
                    showRecords(item.events, name: item.name.map { Text(verbatim: $0) } ?? Text("No category"))
                } label: {
                    HStack {
                        if let name = item.name { Text(verbatim: name) } else { Text("No category") }
                        Spacer()
                        money(item.change, item.estimates.change, signed: true)
                    }.contentShape(.rect)
                }.buttonStyle(.plain).disabled(item.events.isEmpty)
            }
        } else {
            Text("No complete comparison is available in this scope.").foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var places: some View {
        if let data = result.places {
            if data.places.isEmpty && data.notOnMapCount == 0 { empty }
            if !data.places.isEmpty {
                MacPlacesMap(places: data.places, currency: result.input.reportingCurrency, showRecords: showRecords)
            }
            ForEach(data.places) { place in
                Button {
                    showRecords(place.events, name: Text(verbatim: place.name), period: report.covered)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: place.name)
                            if let address = place.address { Text(verbatim: address).foregroundStyle(.secondary) }
                        }
                        Spacer()
                        Text(verbatim: place.recordCount.formatted(.number.locale(locale))).foregroundStyle(.secondary)
                        money(place.total, place.isEstimated)
                    }.contentShape(.rect)
                }.buttonStyle(.plain)
            }
            unmapped("No place", data.noPlace)
            unmapped("No map position", data.noMapPosition)
        } else {
            Text("Report unavailable")
        }
    }

    @ViewBuilder private func unmapped(_ title: LocalizedStringKey, _ item: NativePlacesUnmapped) -> some View {
        if !item.isEmpty {
            Button {
                showRecords(item.events, name: Text(title), period: report.covered)
            } label: {
                HStack {
                    Text(title)
                    Spacer()
                    Text(verbatim: item.count.formatted(.number.locale(locale))).foregroundStyle(.secondary)
                    money(item.total, item.isEstimated)
                }.contentShape(.rect)
            }.buttonStyle(.plain)
        }
    }

    private func readable(@ViewBuilder _ rows: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) { rows() }
            .frame(maxWidth: 640, alignment: .leading)
    }

    private var empty: some View {
        Text("No spending in this period").foregroundStyle(.secondary)
    }

    private func money(_ value: ExactQuantity?, _ estimated: Bool, signed: Bool = false) -> some View {
        LumenMoneyText(
            money: value?.quantizedMoney?.money, currency: result.input.reportingCurrency,
            size: .row, signed: signed, estimated: estimated)
    }
}
