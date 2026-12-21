import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacOverview: View {
    @Environment(\.locale) private var locale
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
    let showRecords: MacShowRecords
    @Binding var reportMonth: Int
    let showWeek: (NativeOverviewWeek) -> Void
    @Environment(\.amountsHidden) private var hidden
    private var snapshot: NativeOverviewSnapshot { report.snapshot }
    private var capital: NativeOverviewCapital { snapshot.capital }

    private var visible: [DashboardBlock] {
        let entries = ledger.dashboard?.blocks ?? NativeOverviewState.defaultBlocks
        if entries == NativeOverviewState.defaultBlocks, !hidden {
            return defaults(entries)
        }
        return entries.filter { block in
            guard !block.hidden else { return false }
            switch block.kind {
            case .dayCount: return ledger.isPersonalBook && display.available
            case .goals: return snapshot.firstGoal != nil
            default: return block.kind.macTitle != nil
            }
        }
    }

    private func defaults(_ entries: [DashboardBlock]) -> [DashboardBlock] {
        let multiple = capital.assets.count > 1 || !capital.liabilities.isEmpty
        let sparse = report.sparse || report.future
        var blocks = entries.filter { includes($0, sparse: sparse, multiple: multiple) }
        if sparse, let index = blocks.firstIndex(where: { $0.kind == .accounts }) {
            let accounts = blocks.remove(at: index)
            blocks.insert(accounts, at: empty ? 0 : 1)
        }
        return blocks
    }

    private func includes(_ block: DashboardBlock, sparse: Bool, multiple: Bool) -> Bool {
        switch block.kind {
        case .week: return !sparse && snapshot.week.days.contains { !$0.eventIDs.isEmpty }
        case .topSpending: return !sparse && snapshot.week.categories.count > 1
        case .categories: return !report.future && snapshot.categories.count > 1
        case .netWorth: return multiple && !empty
        case .assets: return capital.assets.count > 1 && !empty
        case .liabilities: return !capital.liabilities.isEmpty && !empty
        case .goals: return snapshot.firstGoal != nil
        case .insights: return !report.future && (!empty || ledger.dashboard?.workInsight != nil)
        default: return true
        }
    }

    var body: some View {
        ScrollView {
            ViewThatFits(in: .horizontal) {
                pageTools.labelStyle(.titleAndIcon)
                pageTools.labelStyle(.iconOnly)
            }.padding([.horizontal, .top])
            MacOverviewBlocks(blocks: visible) { card($0) }.padding()
            if visible.isEmpty {
                ContentUnavailableView("No visible blocks", systemImage: "rectangle.grid.2x2")
            }
            if ledger.dashboardFailed {
                Button("Reload Overview settings") { Task { await ledger.loadDashboard() } }
            }
        }.navigationTitle(String(localized: LocalizedStringResource("Overview", locale: locale)))
            .task(id: report.request.today) {
                guard ledger.isPersonalBook else { return }
                await display.refresh(root: ledger.store?.root)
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
        case .topSpending:
            MacCategoryBlock(
                values: snapshot.week.categories, period: snapshot.week.period, week: snapshot.week.period,
                showRecords: showRecords)
        case .categories:
            MacCategoryBlock(
                values: snapshot.categories, period: snapshot.query.period, week: nil, showRecords: showRecords)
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
        case .liabilities, .assets:
            MacPositionBlock(report: report, liabilities: kind == .liabilities, selection: capitalSelection)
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
                            showRecords(
                                trip.linkedEventIDs.map { EntityID<LedgerEvent>($0) },
                                name: Text(verbatim: trip.definition.name))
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
    private var accounts: some View {
        MacBlock("Accounts", action: position(.accounts)) {
            MacFinancialDateText(day: report.request.today).foregroundStyle(.secondary)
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
        let week = snapshot.week
        return MacBlock("Week", action: hidden ? nil : { showWeek(week) }) {
            MacPeriodText(period: week.period).foregroundStyle(.secondary)
            if report.future {
                Text("This month hasn’t started yet.")
            } else {
                LumenMoneyText(money: week.total?.quantizedMoney?.money, estimated: week.estimates.current)
                if !hidden {
                    MacWeekDays(week: week, showRecords: showRecords)
                    if let delta = week.change {
                        LabeledContent("Change from last week") {
                            LumenMoneyText(
                                money: delta.quantizedMoney?.money, size: .row, signed: true,
                                estimated: week.estimates.change)
                        }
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
        MacUpcomingBlock(report: report) { item in
            if let event = item.eventID {
                showRecords([event], day: item.date)
            } else {
                reportMonth = item.date.year * 100 + item.date.month
                planning(item.kind == .subscription ? .subscription : .payment)()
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
                            Text(title); Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                        }
                    }.buttonStyle(.plain)
                } else {
                    Text(title)
                }
            }.font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
            content
        }.frame(maxWidth: .infinity, alignment: .leading).macCard()
    }
}

struct MacMoneyText: View {
    let money: Money
    var body: some View { LumenMoneyText(money: money, size: .row) }
}

extension MacOverview {
    private var pageTools: some View {
        HStack {
            Spacer()
            Button("Trips", systemImage: "suitcase") { showingTrips = true }
                .help("Trips").disabled(hidden || ledger.dashboard == nil).accessibilityIdentifier("trips")
            Button("Customize Overview", systemImage: "slider.horizontal.3") { editing = true }
                .help("Customize Overview").disabled(!ledger.canSave || ledger.dashboard == nil)
                .accessibilityIdentifier("customizeOverview")
        }.fixedSize()
    }
}
