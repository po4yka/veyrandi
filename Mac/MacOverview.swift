import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacOverview: View {
    let ledger: MacLedger
    @Binding var planKind: MacPlanKind
    let capitalSelection: MacCapitalSelection
    @Environment(MacTimeDisplay.self) private var display
    @State private var editing = false
    @State private var showingTrips = false
    let report: MacReport
    let empty: Bool
    @Binding var showingHistory: Bool
    @Binding var page: MacPage
    let account: (MacReport.Balance) -> Void
    let showRecords: ([EntityID<LedgerEvent>]) -> Void
    @Environment(\.amountsHidden) private var hidden
    private var snapshot: NativeOverviewSnapshot { report.snapshot }
    private var capital: NativeOverviewCapital { snapshot.capital }

    private var visible: [DashboardBlock] {
        let entries = ledger.dashboard?.blocks ?? NativeOverviewState.defaultBlocks
        return entries.filter { block in
            guard !block.hidden else { return false }
            switch block.kind {
            case .dayCount: return ledger.isPersonalBook && display.available
            case .goals: return snapshot.firstGoal != nil
            default: return block.kind.macTitle != nil
            }
        }
    }

    var body: some View {
        ScrollView {
            MacOverviewBlocks(blocks: visible) { card($0) }.padding()
            if visible.isEmpty {
                ContentUnavailableView("No visible blocks", systemImage: "rectangle.grid.2x2")
            }
            if ledger.dashboardFailed {
                Button("Reload Overview settings") { Task { await ledger.loadDashboard() } }
            }
        }.navigationTitle("Overview")
            .task(id: report.request.today) {
                guard ledger.isPersonalBook else { return }
                await display.refresh(root: ledger.store?.root)
            }
            .toolbar {
                Button("Trips", systemImage: "suitcase") { showingTrips = true }
                    .disabled(hidden || ledger.dashboard == nil).accessibilityIdentifier("trips")
                Button("Customize Overview", systemImage: "slider.horizontal.3") { editing = true }
                    .disabled(!ledger.canSave || ledger.dashboard == nil)
                    .accessibilityIdentifier("customizeOverview")
            }
            .focusedSceneValue(
                \.macTrips, hidden || ledger.dashboard == nil || editing || showingTrips ? nil : $showingTrips
            )
            .sheet(isPresented: $showingTrips) {
                MacTrips(ledger: ledger, request: report.request, showRecords: showRecords)
                    .modifier(MacSheetPrivacy())
            }
            .sheet(isPresented: $editing) {
                if let value = ledger.dashboard { MacDashboardEditor(ledger: ledger, initial: value) }
            }
    }

    @ViewBuilder private func card(_ kind: DashboardBlockKind) -> some View {
        switch kind {
        case .cashFlow: MacCashFlow(report: report, ledger: ledger, showRecords: showRecords)
        case .dayCount: dayCount
        case .insights: MacWorkInsight(ledger: ledger, report: report)
        case .accounts: accounts
        case .week: weekly
        case .topSpending: if !empty { categories(snapshot.week.categories, title: "Top spending") }
        case .categories: if !empty { categories(report.categories, title: "Categories") }
        default: capitalCard(kind)
        }
    }

    @ViewBuilder private var weekly: some View { if !empty { week } }

    @ViewBuilder private var dayCount: some View {
        if ledger.isPersonalBook && display.available {
            MacBlock("Life-time estimate") {
                if hidden { Text("Amounts hidden") } else { display.range }
            }
        }
    }

    @ViewBuilder private func capitalCard(_ kind: DashboardBlockKind) -> some View {
        switch kind {
        case .netWorth, .capital:
            if !empty || kind == .capital {
                MacCapitalTrend(capital: capital, display: ledger.display, chart: capitalSelection)
            }
        case .liabilities:
            if !empty {
                positions(
                    capital.liabilities, title: "Liabilities", amount: capital.liabilityTotal,
                    estimated: capital.estimates.liabilities)
            }
        case .assets:
            if !empty {
                positions(
                    capital.assets, title: "Assets", amount: capital.assetTotal, estimated: capital.estimates.assets)
            }
        case .debt: debts
        case .context: trips
        default: planningCard(kind)
        }
    }

    @ViewBuilder private func planningCard(_ kind: DashboardBlockKind) -> some View {
        switch kind {
        case .goals: if let goal = snapshot.firstGoal { goalCard(goal) }
        case .upcomingPayments: if !snapshot.upcoming.isEmpty { upcoming }
        case .plans: plans(.payment)
        case .budget: plans(.budget)
        case .subscriptions: plans(.subscription)
        default: EmptyView()
        }
    }

    private func planning(_ kind: MacPlanKind) -> () -> Void {
        {
            planKind = kind; page = .planning
        }
    }

    private func plans(_ kind: MacPlanKind) -> some View {
        MacBlock(kind.title, action: planning(kind)) {
            let items = report.plans.filter { $0.kind == kind }
            if items.isEmpty { Text("No plans").foregroundStyle(.secondary) }
            ForEach(items.prefix(4)) { item in
                LabeledContent {
                    LumenMoneyText(money: item.amount, size: .row, estimated: item.estimated)
                } label: {
                    Text(verbatim: item.name)
                }
            }
        }
    }

    private func position(_ kind: MacCapitalSelection.Kind) -> () -> Void {
        {
            capitalSelection.kind = kind; page = .capital
        }
    }

    private var debts: some View {
        MacBlock("Debts", action: position(.debts)) {
            let values = (capital.assets + capital.liabilities).filter { $0.kind == .debt }
            if values.isEmpty { Text("No debts").foregroundStyle(.secondary) }
            ForEach(values.prefix(4), id: \.id) { item in
                LabeledContent {
                    LumenMoneyText(money: item.amount, size: .row, estimated: item.isEstimated)
                } label: {
                    Text(verbatim: item.name)
                }
            }
        }
    }

    @ViewBuilder private var trips: some View {
        if let active = ledger.dashboard?.trips.filter({ !$0.isClosed }), !active.isEmpty {
            MacBlock("Trips", action: hidden ? nil : { showingTrips = true }) {
                if hidden {
                    Text("Amounts hidden")
                } else {
                    ForEach(active, id: \.id) { trip in
                        Button {
                            showRecords(trip.linkedEventIDs.map { EntityID<LedgerEvent>($0) })
                        } label: {
                            LabeledContent {
                                LumenMoneyText(money: trip.definition.budget, size: .row)
                            } label: {
                                Text(verbatim: trip.definition.name)
                            }
                        }.buttonStyle(.plain).disabled(trip.linkedEventIDs.isEmpty)
                    }
                }
            }
        }
    }
}

extension MacOverview {
    private func navigate(_ page: MacPage) -> () -> Void {
        { self.page = page }
    }

    private var accounts: some View {
        MacBlock("Accounts", action: position(.accounts)) {
            ForEach(report.balances) { balance in
                HStack {
                    Button {
                        account(balance)
                    } label: {
                        Text(verbatim: balance.name)
                    }
                    .buttonStyle(.link)
                    .accessibilityIdentifier("overviewAccount")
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
        MacBlock("Goal", action: planning(.goal)) {
            if !hidden { Text(verbatim: goal.name) }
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
        MacBlock("Upcoming payments", action: planning(.payment)) {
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
