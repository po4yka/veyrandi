import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

enum MacPlanKind: String, CaseIterable, Identifiable {
    case payment, series, budget, goal, subscription, trip, spending, purchases, life
    var id: String { rawValue }

    static let tables: [Self] = [.payment, .series, .budget, .goal, .subscription]
    static let tools: [Self] = [.trip, .spending, .purchases, .life]

    var hasRows: Bool { Self.tables.contains(self) }

    var title: LocalizedStringKey {
        switch self {
        case .payment: "Payments and income"
        case .series: "Schedules"
        case .budget: "Budgets"
        case .goal: "Goals"
        case .subscription: "Subscriptions"
        case .trip: "Trips and events"
        case .spending: "Spending plans"
        case .purchases: "Purchase decisions"
        case .life: "Life tools"
        }
    }
}

struct MacPlanRow: Identifiable, Sendable {
    enum Item: Sendable {
        case payment(NativeOccurrence)
        case series(NativeRepeatingPaymentRow)
        case budget(BudgetPlan, NativeBudgetEvaluation)
        case goal(NativeGoalEvaluation)
        case subscription(SubscriptionPlan)
    }

    let id: String
    let kind: MacPlanKind
    let name: String
    let date: FinancialDate?
    let amount: Money?
    let estimated: Bool
    let item: Item
    var limit: Money?
    var spent: Money?
    var spentEstimated = false
    var isIncome: Bool {
        switch item {
        case .payment(let occurrence): occurrence.isIncome
        case .series(let rule): rule.isIncome
        default: false
        }
    }

    var dateKey: Int {
        guard let date else { return .max }
        return date.year * 10000 + date.month * 100 + date.day
    }

    private static func payments(snapshot: NativeOverviewSnapshot, read: FinancialEngineRead) throws -> [Self] {
        let book = read.ledger
        let query = snapshot.query
        var rows = try NativeOccurrenceAgenda.occurrences(
            in: book, window: query.period, asOf: query.today
        ).map { entry in
            Self(
                id: entry.id, kind: .payment, name: entry.name, date: entry.dueDate,
                amount: entry.amount, estimated: entry.isEstimate, item: .payment(entry))
        }
        for rule in try NativeOccurrenceAgenda.rules(in: book, asOf: query.today) where !rule.isOnce {
            rows.append(
                Self(
                    id: rule.id.rawValue.uuidString, kind: .series, name: rule.name,
                    date: rule.next?.dueDate, amount: rule.current.amount, estimated: rule.current.isEstimate,
                    item: .series(rule)))
        }
        return rows
    }

    static func rows(snapshot: NativeOverviewSnapshot, read: FinancialEngineRead) throws -> [Self] {
        let book = read.ledger
        let query = snapshot.query
        var rows = try payments(snapshot: snapshot, read: read)
        for budget in snapshot.budgets {
            guard let plan = book.planning.budgets.first(where: { $0.budget.id == budget.id }) else { continue }
            let period = plan.periods.first { $0.definition.dates.contains(query.today) }
            let result = budget.evaluation.calculation.value?.first { $0.period == period?.id }
            rows.append(
                Self(
                    id: budget.id.rawValue.uuidString, kind: .budget, name: budget.name,
                    date: period?.definition.dates.end ?? plan.schedule.horizon.end,
                    amount: result?.remaining?.quantizedMoney?.money, estimated: result?.balanceUsesConversion == true,
                    item: .budget(plan, budget.evaluation), limit: plan.schedule.limit,
                    spent: result?.spending.quantizedMoney?.money,
                    spentEstimated: result?.convertedSpendingDays.isEmpty == false))
        }
        for goal in book.planning.goals where goal.metadata.state.isActive {
            try Task.checkCancellation()
            let value = try NativeGoalAnalysis.evaluate(
                goalID: goal.id, read: read, cutoff: query.today, rates: query.rates)
            let target = value.source.target
            let deadline: FinancialDate?
            if case .amountByDate(let day) = target.definition.policy { deadline = day } else { deadline = nil }
            rows.append(
                Self(
                    id: goal.id.rawValue.uuidString, kind: .goal, name: target.name,
                    date: deadline, amount: value.progress.value?.funded.quantizedMoney?.money,
                    estimated: value.isEstimated, item: .goal(value), limit: target.definition.target))
        }
        for plan in book.planning.subscriptions {
            let state = NativeSubscriptionStatus.state(plan, on: query.today)
            guard state != .deleted else { continue }
            let price = plan.terms.first { $0.metadata.state.isActive && $0.effective.contains(query.today) }
            let next =
                plan.subscription.metadata.state.isActive
                ? snapshot.upcoming.first { $0.subscriptionID == plan.subscription.id }?.date
                    ?? NativeSubscriptionStatus.nextChargeIfAvailable(plan, after: query.today) : nil
            rows.append(
                Self(
                    id: plan.subscription.id.rawValue.uuidString, kind: .subscription,
                    name: plan.subscription.name, date: next, amount: price?.charge.target,
                    estimated: price?.charge.low != price?.charge.target || price?.charge.high != price?.charge.target,
                    item: .subscription(plan)))
        }
        return rows
    }
}

struct MacPlanning: View {
    @Environment(\.locale) private var locale
    let report: MacReport
    let request: MacReport.Request
    let ledger: MacLedger
    @Binding var kind: MacPlanKind
    @Binding var selection: String?
    @Environment(\.amountsHidden) private var hidden
    let showRecords: MacShowRecords
    let editing: Bool
    let resuming: Bool
    @State private var compact = false
    @Environment(\.macInspectorReserve) private var reserve
    let create: () -> Void
    @State private var sort = [KeyPathComparator(\MacPlanRow.dateKey)]

    private var label: LocalizedStringKey {
        switch kind {
        case .budget: "Left"
        case .goal: "Saved"
        case .subscription: "Price"
        default: "Amount"
        }
    }

    private var dateLabel: LocalizedStringKey {
        switch kind {
        case .budget: "Ends"
        case .goal: "Target date"
        case .subscription: "Next charge"
        default: "Date"
        }
    }

    private func sections(divided: Bool) -> some View {
        Picker("Planning", selection: $kind) {
            ForEach(MacPlanKind.tables) { section in Text(section.title).tag(section) }
            if divided { Divider() }
            ForEach(MacPlanKind.tools) { section in Text(section.title).tag(section) }
        }.labelsHidden().accessibilityIdentifier("planKind")
    }

    private var sectionRow: some View {
        HStack {
            ViewThatFits(in: .horizontal) {
                sections(divided: false).pickerStyle(.segmented).fixedSize().padding(.trailing, reserve)
                sections(divided: true).pickerStyle(.menu).fixedSize()
            }
            Spacer(minLength: 0)
            if !editing && kind.hasRows {
                Button(
                    resuming ? LocalizedStringKey("Resume plan") : "Create", systemImage: resuming ? "pencil" : "plus",
                    action: create
                ).fixedSize().disabled(!ledger.canSave || hidden)
                    .accessibilityIdentifier("newPlan")
            }
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            sectionRow
            if kind.hasRows {
                table
            } else {
                tool.frame(maxWidth: .infinity, maxHeight: .infinity).macCard(padding: 12)
                    .opacity(hidden ? 0 : 1).disabled(hidden).accessibilityHidden(hidden)
                    .overlay {
                        if hidden {
                            ContentUnavailableView("Amounts hidden", systemImage: "eye.slash").macCard(padding: 8)
                        }
                    }
            }
        }.onGeometryChange(for: CGFloat.self) {
            $0.size.width
        } action: {
            compact = $0 - reserve < 530
        }
        .onChange(of: kind) { if !kind.hasRows { selection = nil } }
        .padding().navigationTitle(String(localized: LocalizedStringResource("Planning", locale: locale)))
    }

    @ViewBuilder private var tool: some View {
        switch kind {
        case .trip: MacTrips(ledger: ledger, request: request, showRecords: showRecords)
        case .spending: MacSpendingPlans(ledger: ledger, request: request)
        case .purchases:
            MacPurchaseDecisions(ledger: ledger, request: request) { kind = .budget }
        default: MacLifeTools(ledger: ledger, request: request)
        }
    }

    private var table: some View {
        let items = report.plans.filter { $0.kind == kind }
        return Table(items.sorted(using: sort), selection: $selection, sortOrder: $sort) {
            TableColumn("Name", value: \.name) { row in
                VStack(alignment: .leading) {
                    Text(verbatim: row.name)
                    if compact, let date = row.date {
                        MacFinancialDateText(day: date).foregroundStyle(.secondary)
                    }
                }
            }
            if !compact && (kind == .subscription || kind == .payment || kind == .series) {
                TableColumn("Status") { (row: MacPlanRow) in
                    switch row.item {
                    case .subscription(let plan):
                        Text(NativeSubscriptionStatus.state(plan, on: report.request.today).macLabel)
                    case .payment(let item): Text(item.macLabel)
                    case .series(let item): Text(item.macLabel)
                    default: EmptyView()
                    }
                }
            }
            if !compact {
                TableColumn(dateLabel, value: \.dateKey) { (row: MacPlanRow) in
                    if let date = row.date { MacFinancialDateText(day: date) }
                }
            }
            if kind == .budget || kind == .goal {
                TableColumn(kind == .budget ? LocalizedStringKey("Limit") : "Target") { (row: MacPlanRow) in
                    LumenMoneyText(money: row.limit, size: .row).frame(maxWidth: .infinity, alignment: .trailing)
                }.alignment(.trailing)
            }
            if kind == .budget && !compact {
                TableColumn("Spent") { (row: MacPlanRow) in
                    LumenMoneyText(money: row.spent, size: .row, estimated: row.spentEstimated)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }.alignment(.trailing)
            }
            TableColumn(label) { row in
                LumenMoneyText(money: row.amount, size: .row, signed: row.isIncome, estimated: row.estimated)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }.alignment(.trailing)
        }
        .modifier(MacPlanColumns(kind: kind, compact: compact))
        .scrollContentBackground(.hidden)
        .alternatingRowBackgrounds(.disabled)
        .macCard(padding: 8)
        .overlay {
            if items.isEmpty {
                ContentUnavailableView {
                    Label("No plans", systemImage: "calendar.badge.clock")
                } actions: {
                    if !editing { Button("Create", action: create).disabled(!ledger.canSave || hidden) }
                }
            }
        }
    }
}

private struct MacPlanColumns: ViewModifier {
    let kind: MacPlanKind
    let compact: Bool

    func body(content: Content) -> some View {
        content.id([kind.rawValue, compact.description])
            .background(MacTableFit(columns: MacPlanKind.allCases.map { $0 == kind } + [compact]))
    }
}

struct MacPlanDetail: View {
    let row: MacPlanRow
    let ledger: MacLedger
    let read: FinancialEngineRead
    let edit: () -> Void
    let close: () -> Void
    @Environment(\.amountsHidden) private var hidden
    var body: some View {
        MacInspectorContent {
            Text(verbatim: row.name).font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
            if row.kind != .budget {
                if let day = row.date { MacFinancialDateText(day: day).foregroundStyle(.secondary) }
                if row.isIncome { Text("Income") }
                LumenMoneyText(money: row.amount, signed: row.isIncome, estimated: row.estimated)
            }
            Divider()
            details
        }.id(read.basis)
    }

    @ViewBuilder private var details: some View {
        switch row.item {
        case .budget(let plan, let evaluation):
            if let today = MacFinancialDateText.localDay(Date()) {
                MacBudgetDetail(
                    ledger: ledger, read: read, plan: plan, evaluation: evaluation, today: today, edit: edit,
                    close: close
                )
            }
        case .goal(let goal):
            LabeledContent("Target") {
                LumenMoneyText(money: goal.source.target.definition.target, size: .row)
            }
            LabeledContent("Left") {
                LumenMoneyText(
                    money: goal.progress.value?.needed?.quantizedMoney?.money,
                    size: .row, estimated: goal.isEstimated)
            }
            editButton
            MacGoalContributions(goal: goal.source, ledger: ledger, read: read)
        case .payment(let occurrence):
            MacPaymentDetail(ledger: ledger, read: read, occurrence: occurrence, close: close)
        case .series(let rule):
            MacSeriesDetail(ledger: ledger, read: read, rule: rule, edit: edit, close: close)
        case .subscription(let plan):
            if let today = MacFinancialDateText.localDay(Date()) {
                MacSubscriptionDetail(
                    ledger: ledger, read: read, plan: plan, today: today, edit: edit, close: close
                )
            }
        }
    }

    private var editButton: some View {
        Button("Edit", action: edit).disabled(!ledger.canSave || hidden)
    }
}
