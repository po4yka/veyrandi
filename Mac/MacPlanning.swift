import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

enum MacPlanKind: String, CaseIterable, Identifiable {
    case payment, budget, goal, subscription
    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .payment: "Payments"
        case .budget: "Budgets"
        case .goal: "Goals"
        case .subscription: "Subscriptions"
        }
    }
}

struct MacPlanRow: Identifiable, Sendable {
    enum Item: Sendable {
        case payment(NativeOccurrence)
        case budget(BudgetPlan, BudgetPeriodCalculation?)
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
    var dateKey: Int {
        guard let date else { return .max }
        return date.year * 10000 + date.month * 100 + date.day
    }

    static func rows(snapshot: NativeOverviewSnapshot, read: FinancialEngineRead) throws -> [Self] {
        let book = read.ledger
        let query = snapshot.query
        var rows = try NativeOccurrenceAgenda.occurrences(
            in: book, window: query.period, asOf: query.today
        ).map { entry in
            Self(
                id: entry.id, kind: .payment, name: entry.name, date: entry.dueDate,
                amount: entry.amount, estimated: entry.isEstimate, item: .payment(entry))
        }
        for budget in snapshot.budgets {
            guard let plan = book.planning.budgets.first(where: { $0.budget.id == budget.id }) else { continue }
            let period = plan.periods.first { $0.definition.dates.contains(query.today) }
            let result = budget.evaluation.calculation.value?.first { $0.period == period?.id }
            rows.append(
                Self(
                    id: budget.id.rawValue.uuidString, kind: .budget, name: budget.name,
                    date: period?.definition.dates.end ?? plan.schedule.horizon.end,
                    amount: result?.remaining?.quantizedMoney?.money, estimated: result?.balanceUsesConversion == true,
                    item: .budget(plan, result)))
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
                    estimated: value.isEstimated, item: .goal(value)))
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
    let report: MacReport
    let ledger: MacLedger
    @Binding var kind: MacPlanKind
    @Binding var selection: String?
    let create: () -> Void
    @Environment(\.amountsHidden) private var hidden
    @State private var sort = [KeyPathComparator(\MacPlanRow.dateKey)]

    private var label: LocalizedStringKey {
        switch kind {
        case .budget: "Remaining"
        case .goal: "Saved"
        case .payment: "Amount"
        case .subscription: "Price"
        }
    }

    var body: some View {
        let items = report.plans.filter { $0.kind == kind }
        VStack(spacing: 12) {
            HStack {
                Picker("Planning", selection: $kind) {
                    ForEach(MacPlanKind.allCases) { section in Text(section.title).tag(section) }
                }.pickerStyle(.segmented).labelsHidden().accessibilityIdentifier("planKind")
                Button("New", systemImage: "plus", action: create).disabled(!ledger.canSave || hidden)
                    .accessibilityIdentifier("newPlan")
            }
            Table(items.sorted(using: sort), selection: $selection, sortOrder: $sort) {
                TableColumn("Name", value: \.name)
                if kind == .subscription {
                    TableColumn("Status") { (row: MacPlanRow) in
                        if case .subscription(let plan) = row.item {
                            Text(NativeSubscriptionStatus.state(plan, on: report.request.today).macLabel)
                        }
                    }
                }
                TableColumn("Date", value: \.dateKey) { (row: MacPlanRow) in
                    if let date = row.date { MacFinancialDateText(day: date) }
                }
                TableColumn(label) { row in
                    LumenMoneyText(money: row.amount, size: .row, estimated: row.estimated)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .scrollContentBackground(.hidden)
            .overlay {
                if items.isEmpty {
                    ContentUnavailableView("No plans", systemImage: "calendar.badge.clock")
                }
            }
        }.padding().navigationTitle("Planning")
    }
}

struct MacPlanDetail: View {
    let row: MacPlanRow
    let ledger: MacLedger
    let read: FinancialEngineRead
    let edit: () -> Void
    let close: () -> Void
    @Environment(\.amountsHidden) private var hidden
    @State private var date = Date()
    @State private var failed = false
    @State private var confirming = false

    var body: some View {
        Form {
            Text(verbatim: row.name).font(.body.weight(.medium))
            if let day = row.date { MacFinancialDateText(day: day) }
            LumenMoneyText(money: row.amount, estimated: row.estimated)
            switch row.item {
            case .budget(let plan, let result):
                LabeledContent("Limit") {
                    LumenMoneyText(money: plan.schedule.limit, size: .row)
                }
                LabeledContent("Spending") {
                    LumenMoneyText(
                        money: result?.spending.quantizedMoney?.money, size: .row,
                        estimated: result?.convertedSpendingDays.isEmpty == false)
                }
                if plan.budget.definition.mode == .expenseLimit { editButton }
            case .goal(let goal):
                LabeledContent("Target") {
                    LumenMoneyText(money: goal.source.target.definition.target, size: .row)
                }
                LabeledContent("Remaining") {
                    LumenMoneyText(
                        money: goal.progress.value?.needed?.quantizedMoney?.money,
                        size: .row, estimated: goal.isEstimated)
                }
                editButton
                MacGoalContributions(goal: goal.source, ledger: ledger, read: read).id(read.basis)
            case .payment(let occurrence):
                payment(occurrence)
            case .subscription(let plan):
                if let today = MacFinancialDateText.localDay(Date()) {
                    MacSubscriptionDetail(
                        ledger: ledger, read: read, plan: plan, today: today, edit: edit, close: close
                    ).id(read.basis)
                }
            }
            if failed { Text("Could not save. Check the book and try again.") }
        }.formStyle(.grouped).scrollContentBackground(.hidden)
    }

    private var editButton: some View {
        Button("Edit", action: edit).disabled(!ledger.canSave || hidden)
    }

    @ViewBuilder private func payment(_ occurrence: NativeOccurrence) -> some View {
        if occurrence.isOpen {
            Section {
                Button("Record payment") { confirming = true }
                    .disabled(!occurrence.isDue || occurrence.isEstimate || !occurrence.payments.isEmpty)
                    .confirmationDialog("Record payment?", isPresented: $confirming) {
                        Button("Record payment") {
                            change { try NativeOccurrenceCommands.approve(occurrence, read: read, stamp: $0) }
                        }
                    }
                Button("Skip payment") {
                    change { try NativeOccurrenceCommands.skip(occurrence, read: read, stamp: $0) }
                }.disabled(!occurrence.payments.isEmpty)
                DatePicker("New date", selection: $date, displayedComponents: .date)
                Button("Postpone") {
                    guard let day = MacFinancialDateText.localDay(date) else { return }
                    change { try NativeOccurrenceCommands.postpone(occurrence, to: day, read: read, stamp: $0) }
                }.disabled(MacFinancialDateText.localDay(date).map { $0 <= occurrence.dueDate } ?? true)
            }.disabled(!ledger.canSave || hidden)
        } else if occurrence.status == .skipped {
            Text("Skipped")
        } else {
            Text("Paid")
        }
    }

    private func change(_ make: @escaping (NativeOccurrenceStamp) throws -> NativeOccurrencePrepared) {
        Task {
            failed =
                !(await ledger.apply(in: read) { device, now in
                    try make(.init(operationID: UUID(), deviceID: device, instant: now)).command
                })
            if !failed { close() }
        }
    }
}
