import Charts
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacWeekDays: View {
    let week: NativeOverviewWeek
    let showRecords: MacShowRecords
    @Environment(\.locale) private var locale
    private var ink: Color { Color("ShellChartInk", bundle: .presentation) }

    var body: some View {
        let values = week.days.map { day in
            day.complete && day.canSelect ? OverviewChartGeometry.value(day.netSpending) : nil
        }
        let high = max(values.compactMap { $0 }.max() ?? 0, 0)
        let low = min(values.compactMap { $0 }.min() ?? 0, 0)
        let scale = high > low ? high - low : 1
        HStack(spacing: 8) {
            ForEach(week.days.indices, id: \.self) { index in
                let day = week.days[index]
                let value = values[index] ?? 0
                Button {
                    showRecords(day.eventIDs, day: day.date)
                } label: {
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: Lumen.barRadius)
                            .fill(ink.opacity(0.08))
                            .frame(maxWidth: 20).frame(height: 66)
                            .overlay(alignment: .top) {
                                RoundedRectangle(cornerRadius: Lumen.barRadius)
                                    .fill(ink).frame(height: 66 * abs(value) / scale)
                                    .offset(y: 66 * (high - max(value, 0)) / scale)
                            }
                        Text(day.date.day, format: .number).font(Font.allo(.footnote))
                    }.frame(maxWidth: .infinity).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .disabled(day.eventIDs.isEmpty)
                .accessibilityLabel(
                    MacFinancialDateText.label(day.date, locale: locale, calendar: locale.calendar) ?? ""
                )
                .accessibilityValue(readout(day))
                .help(readout(day))
            }
        }
    }

    private func readout(_ day: NativeOverviewDay) -> String {
        guard day.complete, day.canSelect, let money = day.netSpending.quantizedMoney?.money else {
            return String(localized: LocalizedStringResource("Unavailable", locale: locale))
        }
        return LumenFigureParts.spoken(money, locale: locale)
    }
}

struct MacCategoryBlock: View {
    let values: [NativeOverviewCategory]
    let period: FinancialDateRange
    let week: FinancialDateRange?
    let showRecords: MacShowRecords
    @Environment(\.amountsHidden) private var hidden
    @State private var expanded = false

    private var shares: Bool {
        values.count > 1 && values.allSatisfy { $0.complete && $0.percent != nil && !$0.amount.value.isNegative }
    }

    var body: some View {
        MacBlock(
            week == nil ? "Categories" : "Top spending", action: week == nil || hidden ? nil : { expanded.toggle() }
        ) {
            if hidden {
                Text("Amounts hidden")
            } else if values.isEmpty {
                Text("No spending").foregroundStyle(.secondary)
            } else {
                if let week {
                    MacPeriodText(period: week).foregroundStyle(.secondary)
                    if shares { ring }
                } else if shares {
                    strip
                }
                rows(compact: week != nil)
            }
        }
        .sheet(isPresented: $expanded) {
            VStack(alignment: .leading, spacing: 12) {
                if let week { MacPeriodText(period: week) }
                if !hidden {
                    if shares { strip }
                    ScrollView { rows(compact: false) }
                }
                Button("Close") { expanded = false }.keyboardShortcut(.cancelAction)
            }.padding().frame(minWidth: 420, minHeight: 300).modifier(MacSheetPrivacy())
        }
    }

    private var ring: some View {
        Chart(values.indices, id: \.self) { index in
            let value = values[index]
            SectorMark(
                angle: .value("Spending", OverviewChartGeometry.value(value.amount) ?? 0),
                innerRadius: .ratio(0.73), angularInset: 1
            )
            .foregroundStyle(Lumen.category(value.color))
        }.frame(height: 90)
            .overlay {
                if let first = values.first, let id = first.categoryID, let icon = first.icon, let color = first.color {
                    NativeEntityMark(identity: .category(id, icon, color), form: .ring)
                } else {
                    NativeEntityMark(identity: .uncategorized, form: .ring)
                }
            }.accessibilityHidden(true)
    }

    private var strip: some View {
        Chart(values.indices, id: \.self) { index in
            BarMark(
                x: .value("Spending", OverviewChartGeometry.value(values[index].amount) ?? 0), stacking: .normalized
            )
            .foregroundStyle(Lumen.category(values[index].color))
        }.chartXAxis(.hidden).chartYAxis(.hidden).frame(height: 10).clipShape(.capsule).accessibilityHidden(true)
    }

    private func rows(compact: Bool) -> some View {
        VStack(spacing: 8) {
            ForEach(values.indices, id: \.self) { index in
                let value = values[index]
                Button {
                    expanded = false
                    showRecords(value.eventIDs, name: value.macName, period: period)
                } label: {
                    HStack {
                        Circle().fill(Lumen.category(value.color)).frame(width: 8, height: 8).accessibilityHidden(true)
                        if value.isOther {
                            Text("Other")
                        } else if let name = value.name {
                            Text(verbatim: name)
                        } else {
                            Text("No category")
                        }
                        Spacer()
                        if let percent = compact ? value.compactPercent : value.percent {
                            Text(
                                percent.decimalValue / 100, format: .percent.precision(.fractionLength(compact ? 0 : 2))
                            )
                            .foregroundStyle(.secondary).fixedSize()
                        }
                        if !compact {
                            LumenMoneyText(
                                money: value.complete ? value.amount.quantizedMoney?.money : nil,
                                size: .row, estimated: value.isEstimated)
                        }
                    }.contentShape(.rect)
                }.buttonStyle(.plain).disabled(value.eventIDs.isEmpty)
            }
        }
    }
}

struct MacPositionBlock: View {
    let report: MacReport
    let liabilities: Bool
    let selection: MacCapitalSelection
    @Environment(\.amountsHidden) private var hidden
    private var capital: NativeOverviewCapital { report.snapshot.capital }
    private var items: [NativeOverviewPosition] { liabilities ? capital.liabilities : capital.assets }
    private var ink: Color { Color("ShellChartInk", bundle: .presentation) }

    var body: some View {
        MacBlock(
            liabilities ? "Liabilities" : "Assets",
            action: hidden
                ? nil
                : {
                    selection.insight = liabilities ? .liabilities : .assets
                }
        ) {
            MacFinancialDateText(day: capital.asOf).foregroundStyle(.secondary)
            known
            if !hidden {
                if liabilities { changes } else { composition }
            }
        }
    }

    private var known: some View {
        MacKnownAmount(
            total: liabilities ? capital.liabilityTotal : capital.assetTotal,
            estimated: liabilities ? capital.estimates.liabilities : capital.estimates.assets,
            known: liabilities ? capital.partial?.liabilities : capital.partial?.assets,
            knownEstimated: liabilities
                ? capital.partial?.estimates.liabilities == true : capital.partial?.estimates.assets == true)
    }

    @ViewBuilder private var changes: some View {
        if let delta = capital.liabilityChange {
            LabeledContent {
                LumenMoneyText(money: delta.amount, size: .row, signed: true, estimated: delta.isEstimated)
            } label: {
                VStack(alignment: .leading) {
                    Text("Change since")
                    MacFinancialDateText(day: delta.basisDate)
                }
            }
        }
        let points = capital.monthly
        if points.count >= 2 && points.allSatisfy({ $0.liabilities != nil }) {
            Chart(points.indices, id: \.self) { index in
                if let amount = points[index].liabilities {
                    LineMark(x: .value("Month", index), y: .value("Liabilities", amount.amount.doubleApproximation))
                        .foregroundStyle(ink)
                }
            }.chartXAxis(.hidden).chartYAxis(.hidden).frame(height: 48).accessibilityHidden(true)
        }
        if let payment = report.nextPayment {
            Text("Next payment")
            LabeledContent {
                LumenMoneyText(money: payment.amount, size: .row)
            } label: {
                MacFinancialDateText(day: payment.date)
            }
        }
    }

    private func shade(_ index: Int) -> Color { ink.opacity(max(0.25, 1 - Double(index) * 0.19)) }

    @ViewBuilder private var composition: some View {
        if items.count > 1 && items.allSatisfy({ $0.share != nil && $0.amount != nil }) {
            Chart(items.indices, id: \.self) { index in
                if let value = items[index].amount {
                    BarMark(x: .value("Assets", value.amount.doubleApproximation), stacking: .normalized)
                        .foregroundStyle(shade(index))
                }
            }.chartXAxis(.hidden).chartYAxis(.hidden).frame(height: 10).clipShape(.capsule).accessibilityHidden(true)
        }
        ForEach(items.indices.prefix(4), id: \.self) { index in
            let item = items[index]
            HStack {
                Circle().fill(shade(index)).frame(width: 8, height: 8).accessibilityHidden(true)
                Text(verbatim: item.name)
                Spacer()
                if let percent = item.compactPercent {
                    Text(percent.decimalValue / 100, format: .percent)
                }
            }
        }
    }
}

struct MacPositionList: View {
    let capital: NativeOverviewCapital
    let liabilities: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.amountsHidden) private var hidden

    var body: some View {
        let items = liabilities ? capital.liabilities : capital.assets
        VStack(alignment: .leading, spacing: 12) {
            Text(liabilities ? LocalizedStringKey("Liabilities") : "Assets").font(Font.allo(.body, weight: .medium))
            MacFinancialDateText(day: capital.asOf)
            MacKnownAmount(
                total: liabilities ? capital.liabilityTotal : capital.assetTotal,
                estimated: liabilities ? capital.estimates.liabilities : capital.estimates.assets,
                known: liabilities ? capital.partial?.liabilities : capital.partial?.assets,
                knownEstimated: liabilities
                    ? capital.partial?.estimates.liabilities == true : capital.partial?.estimates.assets == true)
            if !hidden && items.isEmpty {
                ContentUnavailableView("No positions", systemImage: "list.bullet")
            } else if !hidden {
                List(items, id: \.id) { item in
                    LabeledContent {
                        LumenMoneyText(money: item.amount, size: .row, estimated: item.isEstimated)
                    } label: {
                        Text(verbatim: item.name)
                        MacPositionGap(item: item)
                    }
                }
            }
            Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
        }.padding().frame(minWidth: 420, minHeight: 320)
    }
}

struct MacPositionGap: View {
    let item: NativeOverviewPosition
    var body: some View {
        switch item.gap {
        case .price: Text("Check the latest price in Capital.")
        case .rate: Text("Check the exchange rate for this currency.")
        case .notOpened: Text("Check the account opening date.")
        case nil: EmptyView()
        }
    }
}

struct MacUpcomingBlock: View {
    let report: MacReport
    let open: (NativeOverviewUpcoming) -> Void
    @State private var expanded = false
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.locale) private var locale

    var body: some View {
        MacBlock("Upcoming payments", action: hidden ? nil : { expanded = true }) {
            MacPeriodText(period: report.upcomingPeriod).foregroundStyle(.secondary)
            if !hidden {
                ForEach(report.snapshot.upcoming.prefix(4), id: \.id) { item in row(item) }
            } else {
                Text("Amounts hidden")
            }
        }
        .sheet(isPresented: $expanded) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Upcoming payments").font(Font.allo(.body, weight: .medium))
                MacPeriodText(period: report.upcomingPeriod)
                List(report.snapshot.upcoming, id: \.id) { item in row(item) }
                Button("Close") { expanded = false }.keyboardShortcut(.cancelAction)
            }.padding().frame(minWidth: 440, minHeight: 320)
                .modifier(MacSheetPrivacy()).environment(\.locale, locale)
        }
    }

    private func row(_ item: NativeOverviewUpcoming) -> some View {
        Button {
            expanded = false
            open(item)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: item.title)
                    MacFinancialDateText(day: item.date).foregroundStyle(.secondary)
                }
                Spacer()
                LumenMoneyText(money: item.amount, size: .row, estimated: item.isEstimated)
                Image(systemName: "chevron.forward").font(Font.allo(.footnote)).foregroundStyle(.secondary)
            }.contentShape(.rect)
        }.buttonStyle(.plain)
    }
}
