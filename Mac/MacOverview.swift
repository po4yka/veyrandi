import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacOverview: View {
    let report: MacReport
    let empty: Bool
    @Binding var showingHistory: Bool
    @Binding var page: MacPage
    let account: (MacReport.Balance) -> Void
    let showRecords: ([EntityID<LedgerEvent>]) -> Void
    @Environment(\.amountsHidden) private var hidden
    private var snapshot: NativeOverviewSnapshot { report.snapshot }
    private var capital: NativeOverviewCapital { snapshot.capital }
    private var analytics: Bool { page == .analytics }

    var body: some View {
        ScrollView {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 380, maximum: 720), spacing: Lumen.cardGap, alignment: .top)],
                alignment: .center, spacing: Lumen.cardGap
            ) {
                MacCashFlow(report: report, showRecords: showRecords)
                if analytics {
                    categories(snapshot.categories, title: "Categories")
                    week
                    categories(snapshot.week.categories, title: "Top spending")
                    MacCapitalTrend(capital: capital)
                } else {
                    if !empty {
                        week
                        categories(snapshot.week.categories, title: "Top spending")
                        MacCapitalTrend(capital: capital)
                        positions(
                            capital.liabilities, title: "Liabilities", amount: capital.liabilityTotal,
                            estimated: capital.estimates.liabilities)
                        positions(
                            capital.assets, title: "Assets", amount: capital.assetTotal,
                            estimated: capital.estimates.assets)
                        if let goal = snapshot.firstGoal { goalCard(goal) }
                    }
                    accounts
                    if !snapshot.upcoming.isEmpty { upcoming }
                    if !empty { categories(report.categories, title: "Categories") }
                }
            }.padding()
        }
        .navigationTitle(analytics ? LocalizedStringKey("Analytics") : "Overview")
    }

    private func navigate(_ page: MacPage) -> () -> Void {
        { self.page = page }
    }

    private var accounts: some View {
        MacBlock("Accounts", action: navigate(.capital)) {
            ForEach(report.balances) { balance in
                HStack {
                    Button {
                        account(balance)
                    } label: {
                        Text(verbatim: balance.name)
                    }
                    .buttonStyle(.link)
                    Spacer()
                    if let amount = balance.amount {
                        LumenMoneyText(money: amount, size: .row)
                            .accessibilityIdentifier("accountBalance")
                    } else {
                        Text("Balance unavailable")
                    }
                }
            }
            if empty {
                Button("Import history…") { showingHistory = true }
                    .accessibilityIdentifier("historyOffer")
            }
        }
    }

    private var week: some View {
        MacBlock("Week", action: navigate(.analytics)) {
            MacFinancialDateText(day: snapshot.week.period.start)
                .foregroundStyle(.secondary)
            LumenMoneyText(
                money: snapshot.week.total?.quantizedMoney?.money,
                estimated: snapshot.week.estimates.current)
            if let prior = snapshot.week.previousTotal {
                LabeledContent("Previous week") {
                    LumenMoneyText(
                        money: prior.quantizedMoney?.money, size: .row,
                        estimated: snapshot.week.estimates.previous)
                }
            }
            if let delta = snapshot.week.change {
                LabeledContent("Change") {
                    LumenMoneyText(
                        money: delta.quantizedMoney?.money, size: .row, signed: true,
                        estimated: snapshot.week.estimates.change)
                }
            }
        }
    }

    private func categories(_ values: [NativeOverviewCategory], title: LocalizedStringKey) -> some View {
        MacBlock(title) {
            if hidden {
                Text("Amounts hidden")
            } else if values.isEmpty {
                Text("No spending").foregroundStyle(.secondary)
            } else {
                ForEach(Array(values.enumerated()), id: \.offset) { _, value in
                    Button {
                        showRecords(value.eventIDs)
                    } label: {
                        VStack(spacing: 4) {
                            HStack {
                                if value.isOther {
                                    Text("Other")
                                } else if let name = value.name {
                                    Text(verbatim: name)
                                } else {
                                    Text("Uncategorized")
                                }
                                Spacer()
                                if let percent = value.compactPercent {
                                    Text(percent.decimalValue / 100, format: .percent).foregroundStyle(.secondary)
                                }
                                LumenMoneyText(
                                    money: value.complete ? value.amount.quantizedMoney?.money : nil,
                                    size: .row, estimated: value.isEstimated)
                            }
                            if let percent = value.percent {
                                ProgressView(value: percent.doubleApproximation, total: 100)
                                    .accessibilityHidden(true)
                            }
                        }.contentShape(.rect)
                    }.buttonStyle(.plain).disabled(value.eventIDs.isEmpty)
                }
            }
        }
    }

    private func positions(
        _ items: [NativeOverviewPosition], title: LocalizedStringKey, amount: Money?, estimated: Bool
    ) -> some View {
        MacBlock(title, action: navigate(.capital)) {
            LumenMoneyText(money: amount, estimated: estimated)
            if !hidden {
                ForEach(items.prefix(4), id: \.id) { item in
                    LabeledContent {
                        LumenMoneyText(money: item.amount, size: .row, estimated: item.isEstimated)
                    } label: {
                        Text(verbatim: item.name)
                    }
                }
            }
        }
    }

    private func goalCard(_ goal: NativeOverviewGoal) -> some View {
        MacBlock("Goal", action: navigate(.planning)) {
            Text(verbatim: goal.name)
            LumenMoneyText(money: goal.progress.value?.funded.quantizedMoney?.money, estimated: goal.isEstimated)
            if !hidden, let percent = goal.compactPercent {
                ProgressView(value: min(100, percent.doubleApproximation), total: 100)
            }
            LabeledContent("Remaining") {
                LumenMoneyText(
                    money: goal.progress.value?.needed?.quantizedMoney?.money,
                    size: .row, estimated: goal.isEstimated)
            }
        }
    }

    private var upcoming: some View {
        MacBlock("Upcoming payments", action: navigate(.planning)) {
            ForEach(snapshot.upcoming, id: \.id) { item in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: item.title)
                        MacFinancialDateText(day: item.date).foregroundStyle(.secondary)
                    }
                    Spacer()
                    LumenMoneyText(money: item.amount, size: .row, estimated: item.isEstimated)
                }
            }
        }
    }
}

struct MacBlock<Content: View>: View {
    let title: LocalizedStringKey
    let action: (() -> Void)?
    let content: Content

    init(_ title: LocalizedStringKey, action: (() -> Void)? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.action = action
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Group {
                if let action {
                    Button(action: action) {
                        HStack {
                            Text(title); Image(systemName: "chevron.forward").font(.footnote)
                        }
                    }.buttonStyle(.plain)
                } else {
                    Text(title)
                }
            }.font(.body.weight(.medium)).accessibilityAddTraits(.isHeader)
            content
        }.frame(maxWidth: .infinity, alignment: .leading).macVeil()
    }
}

struct MacMoneyText: View {
    let money: Money
    var body: some View { LumenMoneyText(money: money, size: .row) }
}
