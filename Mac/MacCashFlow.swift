import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCashFlow: View {
    let report: MacReport
    let showRecords: ([EntityID<LedgerEvent>]) -> Void
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.locale) private var locale
    @State private var selected: FinancialDate?
    @State private var hover: FinancialDate?
    @State private var rows = false
    private var days: [NativeOverviewDay] { report.snapshot.days }
    private var focus: NativeOverviewDay? {
        days.first { $0.date == (hover ?? selected) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Cash flow").font(.body.weight(.medium))
                Spacer()
                Picker("Display", selection: $rows) {
                    Label("Chart", systemImage: "chart.bar").tag(false)
                    Label("Table", systemImage: "tablecells").tag(true)
                }.pickerStyle(.segmented).labelsHidden().fixedSize()
            }
            if report.snapshot.report.value?.flowTotalsComplete != true {
                Text("Some exchange rates are missing.").foregroundStyle(.secondary)
            }
            MacCashSummary(report: report)
            if !hidden {
                if rows { dayTable } else { bars }
            }
        }
        .macVeil()
        .onChange(of: hidden) {
            selected = nil; hover = nil
        }
        .onChange(of: report.request) {
            selected = nil; hover = nil
        }
    }

    private var bars: some View {
        let maxValue = days.map { magnitude($0) }.max() ?? 0
        return VStack(spacing: 8) {
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(days, id: \.date) { day in
                    mark(day, maxValue)
                }
            }
            if let day = focus {
                dayRow(day)
            } else {
                HStack(spacing: 16) {
                    Label("Income", systemImage: "circle.fill").foregroundStyle(Lumen.income)
                    Label("Spending", systemImage: "circle.fill").foregroundStyle(Color.accentColor)
                    Spacer()
                }.font(.subheadline).frame(minHeight: 28)
            }
        }
    }

    private func magnitude(_ day: NativeOverviewDay) -> Double {
        guard day.complete else { return 0 }
        return max(abs(value(day.income)), abs(value(day.netSpending)))
    }

    private func value(_ quantity: ExactQuantity) -> Double {
        quantity.quantizedMoney?.money.amount.doubleApproximation ?? 0
    }

    private func mark(_ day: NativeOverviewDay, _ maximum: Double) -> some View {
        let active = day.date == focus?.date
        return Button {
            selected = selected == day.date ? nil : day.date
        } label: {
            VStack(spacing: 4) {
                HStack(alignment: .bottom, spacing: 0) {
                    if day.complete {
                        bar(value(day.income), maximum, Lumen.income)
                        bar(value(day.netSpending), maximum, Color.accentColor)
                    } else {
                        Image(systemName: "questionmark").font(.footnote)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 108, alignment: .bottom)
                .background(.secondary.opacity(active ? 0.15 : 0.04), in: .capsule)
                Text(verbatim: day.date.day.formatted())
                    .font(.footnote).fixedSize()
                    .opacity(day.date.day == 1 || day.date.day.isMultiple(of: 5) || active ? 1 : 0)
                    .frame(width: 1)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!day.canSelect)
        .accessibilityLabel(MacFinancialDateText.label(day.date, locale: locale, calendar: .current) ?? "")
        .accessibilityValue(spoken(day))
        .accessibilityAddTraits(selected == day.date ? .isSelected : [])
        .onHover { inside in
            if inside && day.canSelect { hover = day.date } else if hover == day.date { hover = nil }
        }
    }

    private func spoken(_ day: NativeOverviewDay) -> String {
        guard day.complete, let income = day.income.quantizedMoney?.money,
            let spending = day.netSpending.quantizedMoney?.money
        else { return String(localized: "Unavailable") }
        return [
            String(localized: "Income"), LumenFigureParts.spoken(income, locale: locale),
            String(localized: "Spending"), LumenFigureParts.spoken(spending, locale: locale),
        ].joined(separator: " ")
    }

    private func bar(_ number: Double, _ maximum: Double, _ color: Color) -> some View {
        Capsule()
            .fill(number < 0 ? Lumen.income : color)
            .frame(maxWidth: 12)
            .frame(height: maximum > 0 ? 108 * abs(number) / maximum : 0)
    }

    private var dayTable: some View {
        VStack(spacing: 4) {
            HStack {
                Text("Date")
                Spacer()
                Text("Income")
                Text("Spending").frame(minWidth: 120, alignment: .trailing)
            }.foregroundStyle(.secondary)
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
                LumenMoneyText(
                    money: day.complete ? day.income.quantizedMoney?.money : nil,
                    size: .row, estimated: day.incomeEstimated)
                LumenMoneyText(
                    money: day.complete ? day.netSpending.quantizedMoney?.money : nil,
                    size: .row, estimated: day.expenseEstimated
                )
                .frame(minWidth: 120, alignment: .trailing)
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
