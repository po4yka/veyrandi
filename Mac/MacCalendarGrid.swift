import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCalendarGrid: View {
    enum Month {
        case recorded(NativeCalendarMonth)
        case planned(NativePlannedMonth, NativePlannedDay, NativeSubscriptionMonthCost)

        var blanks: Int {
            switch self {
            case .recorded(let value): value.leadingBlanks
            case .planned(let value, _, _): value.leadingBlanks
            }
        }

        var days: [FinancialDate] {
            switch self {
            case .recorded(let value): value.days.map(\.date)
            case .planned(let value, _, _): value.days.map(\.date)
            }
        }
    }

    let month: Month
    let request: MacReport.Request
    @Binding var selected: FinancialDate?
    let openRecords: MacShowRecords
    let openPlan: (NativePlannedItem.Source) -> Void
    @Environment(\.locale) private var locale

    private var day: FinancialDate? {
        if let selected, month.days.contains(selected) { return selected }
        if month.days.contains(request.today) { return request.today }
        return month.days.first
    }

    private var weekdays: [String] {
        let calendar = locale.calendar
        let names = calendar.shortStandaloneWeekdaySymbols
        return (0..<7).map { names[($0 + calendar.firstWeekday - 1) % 7] }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 7), spacing: 8) {
                    ForEach(weekdays.indices, id: \.self) { index in
                        Text(verbatim: weekdays[index]).foregroundStyle(.secondary)
                    }
                    ForEach(0..<month.blanks, id: \.self) { _ in Color.clear.accessibilityHidden(true) }
                    ForEach(month.days, id: \.self) { date in
                        cell(date)
                    }
                }.padding(4)
            }
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let day {
                        MacFinancialDateText(day: day).fontWeight(.medium)
                        details(day)
                    }
                }.padding(4).frame(maxWidth: .infinity, alignment: .leading)
            }.frame(width: 264)
        }
    }

    private func cell(_ date: FinancialDate) -> some View {
        Button {
            selected = date
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    switch month {
                    case .recorded(let value):
                        let item = value.days[date.day - 1]
                        if !item.isFuture && !item.eventIDs.isEmpty {
                            money(item.spending, estimated: item.estimated)
                        }
                    case .planned(let value, _, _):
                        let item = value.days[date.day - 1]
                        if !item.items.isEmpty {
                            LumenCalendarPayments(day: item, diameter: 24)
                                .accessibilityElement()
                                .accessibilityLabel(Text("Planned payments"))
                                .accessibilityValue(Text(item.items.count, format: .number))
                        }
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 24)
                LumenCalendarNumber(
                    date, today: date == request.today, selected: date == day,
                    onTint: Color(nsColor: .alternateSelectedControlTextColor)
                )
                .tint(Color.accentColor)
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .lineLimit(1)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, minHeight: 56)
            .contentShape(.rect)
        }
        .buttonStyle(.bordered)
        .tint(date == day ? .accentColor : .secondary)
        .accessibilityAddTraits(date == day ? .isSelected : [])
        .accessibilityIdentifier("monthDay\(date.day)")
        .help(MacFinancialDateText.label(date, locale: locale, calendar: locale.calendar) ?? "")
    }

    @ViewBuilder private func details(_ date: FinancialDate) -> some View {
        switch month {
        case .recorded(let value):
            let item = value.days[date.day - 1]
            if !item.isFuture {
                LabeledContent("Spent") { money(item.spending, estimated: item.estimated) }
            }
            if item.eventIDs.isEmpty {
                Text("No transactions").foregroundStyle(.secondary)
            } else {
                Button("Show transactions") { openRecords(item.eventIDs, day: date) }
                    .accessibilityIdentifier("openDayRecords")
            }
            Divider()
            LabeledContent("Spent in the month") { money(value.spending, estimated: value.estimated) }
        case .planned(let value, let total, let cost):
            let item = value.days[date.day - 1]
            if item.items.isEmpty { Text("No planned payments").foregroundStyle(.secondary) }
            ForEach(item.items) { entry in
                Button {
                    openPlan(entry.source)
                } label: {
                    HStack {
                        Text(verbatim: entry.name)
                        Spacer()
                        LumenMoneyText(
                            money: entry.amount, size: .row, signed: entry.isIncome, estimated: entry.isEstimate)
                    }.contentShape(.rect)
                }.buttonStyle(.plain)
            }
            totals(item, title: "Day total")
            Divider()
            totals(total, title: "Planned this month")
            if !cost.rows.isEmpty || !cost.otherCurrency.isEmpty || !cost.isComplete {
                subscriptionCosts(cost)
            }
        }
    }

    @ViewBuilder private func totals(_ day: NativePlannedDay, title: LocalizedStringKey) -> some View {
        if !day.items.isEmpty {
            Text(title).fontWeight(.medium)
            if day.hasGap { Text("Incomplete total") }
            amounts(day.totals, in: day, income: false)
            amounts(day.income, in: day, income: true)
        }
    }

    private func amounts(_ values: [Money], in day: NativePlannedDay, income: Bool) -> some View {
        ForEach(values, id: \.currency) { value in
            LumenMoneyText(
                money: value, size: .row, signed: income,
                estimated: day.items.contains {
                    $0.isIncome == income && $0.amount?.currency == value.currency && $0.isEstimate
                })
        }
    }

    private func subscriptionCosts(_ cost: NativeSubscriptionMonthCost) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            Text("Subscriptions").fontWeight(.medium)
            if !cost.isComplete { Text("Incomplete total") }
            ForEach(cost.rows + cost.otherCurrency) { row in
                Button {
                    openPlan(.subscription(row.id))
                } label: {
                    HStack {
                        Text(verbatim: row.name)
                        Spacer()
                        MacMoneyText(money: row.amount)
                    }.contentShape(.rect)
                }.buttonStyle(.plain)
            }
        }
    }

    private func money(_ value: ExactQuantity?, estimated: Bool) -> some View {
        LumenMoneyText(
            money: value?.quantizedMoney?.money, currency: request.currency, size: .row, estimated: estimated)
    }
}
