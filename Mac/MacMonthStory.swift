import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacMonthStory: View {
    @Environment(\.locale) private var locale
    let story: NativeMonthStory?
    let currency: VeyrandiCore.Currency
    let period: FinancialDateRange?
    let open: MacShowRecords

    var body: some View {
        if let story {
            if !story.hasRecords {
                ContentUnavailableView("There are no records in this month.", systemImage: "calendar")
            } else if !story.isComplete {
                ContentUnavailableView("Some exchange rates are missing.", systemImage: "exclamationmark.triangle")
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        MacPeriodText(period: story.period).fontWeight(.medium)
                        HStack(alignment: .top, spacing: 24) {
                            figure("Income", value: story.income, count: story.incomeRecords)
                            figure("Spent", value: story.spending, count: story.spendingRecords)
                            Spacer()
                            LabeledContent(
                                "Days left", value: story.daysLeft.formatted(.number.locale(locale))
                            ).fixedSize()
                        }
                        Divider()
                        Text("Spending by week").fontWeight(.medium)
                        ForEach(story.weeks, id: \.firstDay) { week in
                            Button {
                                open(Array(week.records), period: week.dates)
                            } label: {
                                HStack {
                                    MacPeriodText(period: week.dates)
                                    if week == story.busiestWeek { Text("Most spending").foregroundStyle(.secondary) }
                                    Spacer()
                                    if week.covered { money(week.spending) }
                                }.contentShape(.rect)
                            }.buttonStyle(.plain).disabled(week.records.isEmpty || !week.covered)
                        }
                        Divider()
                        categories(story)
                    }.padding()
                }
            }
        } else {
            ContentUnavailableView("Report unavailable", systemImage: "calendar")
        }
    }

    private func figure(_ title: LocalizedStringKey, value: ExactQuantity, count: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).foregroundStyle(.secondary)
            LumenMoneyText(
                money: value.quantizedMoney?.money, currency: currency,
                estimated: value.quantizedMoney?.quantization.wasRounded == true)
            LabeledContent("Transactions", value: count.formatted(.number.locale(locale))).fixedSize()
        }
    }

    private func money(_ value: ExactQuantity, estimated: Bool = false) -> some View {
        LumenMoneyText(
            money: value.quantizedMoney?.money, currency: currency, size: .row,
            estimated: estimated || value.quantizedMoney?.quantization.wasRounded == true)
    }

    private func categories(_ story: NativeMonthStory) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Categories").fontWeight(.medium)
            ForEach(story.categories.indices, id: \.self) { index in
                let row = story.categories[index]
                Button {
                    open(row.eventIDs, name: row.macName, period: period)
                } label: {
                    HStack {
                        if row.isOther {
                            Text("Other")
                        } else if let name = row.name {
                            Text(verbatim: name)
                        } else {
                            Text("No category")
                        }
                        Spacer()
                        if let percent = row.percent {
                            Text(percent.decimalValue / 100, format: .percent).foregroundStyle(.secondary)
                        }
                        money(row.amount, estimated: row.isEstimated)
                    }.contentShape(.rect)
                }.buttonStyle(.plain).disabled(row.eventIDs.isEmpty)
            }
        }
    }
}
