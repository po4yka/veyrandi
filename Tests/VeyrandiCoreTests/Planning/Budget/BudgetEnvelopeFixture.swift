import Foundation
import VeyrandiCore

/// A two-period expense-limit budget with three envelope categories.
struct BudgetEnvelopeFixture {
    let space = SpaceID()
    let instant = Date(timeIntervalSince1970: 1_790_208_000)
    let metadata: RecordMetadata
    let budget: Budget
    let groceries: VeyrandiCore.Category
    let eatingOut: VeyrandiCore.Category
    let transport: VeyrandiCore.Category
    let day: FinancialDate

    var reference: ScopedReference<Budget> { .init(spaceID: space, id: budget.id) }
    var categories: [VeyrandiCore.Category] { [groceries, eatingOut, transport] }

    init(mode: BudgetMode = .expenseLimit) throws {
        metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        budget = try Budget(
            metadata: metadata, definition: .init(name: "Household", mode: mode, currency: .eur))
        groceries = try .init(metadata: metadata, name: "Groceries", color: .housing)
        eatingOut = try .init(metadata: metadata, name: "Eating out", color: .housing)
        transport = try .init(metadata: metadata, name: "Transport", color: .housing)
        day = try FinancialDate(year: 2026, month: 9, day: 24)
    }

    func money(_ text: String, _ currency: Currency = .eur) throws -> Money { try Money(text, currency: currency) }

    func schedule(limit: String?, days: Int = 27) throws -> BudgetSchedule {
        try BudgetSchedule(
            anchor: day, cycle: .weeks(2), horizon: .init(start: day, end: day.adding(days: days)),
            limit: limit.map { try money($0) }, rollover: .init())
    }

    func envelope(
        _ category: VeyrandiCore.Category, _ limit: String?, id: EntityID<BudgetRule> = .init(), rank: Int = 0
    ) throws -> BudgetRule {
        try BudgetRule(
            id: id, metadata: metadata, budget: reference, rank: rank,
            selection: .init(categories: [.init(spaceID: space, id: category.id)]),
            limit: limit.map { try money($0) })
    }

    /// Groceries 250.00, Eating out 120.00, Transport 30.00.
    func envelopes() throws -> [BudgetRule] {
        [try envelope(groceries, "250"), try envelope(eatingOut, "120"), try envelope(transport, "30")]
    }

    func move(
        in period: BudgetPeriod, from source: BudgetRule, to destination: BudgetRule, _ amount: String,
        id: EntityID<BudgetLimitMove> = .init()
    ) throws -> BudgetLimitMove {
        try BudgetLimitMove(
            id: id, metadata: metadata, budget: reference, period: period.id, source: source.id,
            destination: destination.id, money: money(amount))
    }

    func plan(
        rules: [BudgetRule], limit: String? = "400", budget: Budget? = nil,
        moves: (BudgetPlan) throws -> [BudgetLimitMove] = { _ in [] }
    ) throws -> BudgetPlan {
        let owner = budget ?? self.budget
        let scheduled = try BudgetPlan.make(budget: owner, schedule: schedule(limit: limit))
        let base = try BudgetPlan(budget: owner, schedule: scheduled.schedule, periods: scheduled.periods, rules: rules)
        return try BudgetPlan(
            budget: owner, schedule: base.schedule, periods: base.periods, rules: rules, limitMoves: moves(base))
    }

    func book(_ plan: BudgetPlan) throws -> LedgerBook {
        try LedgerBook(spaceID: space, catalog: .init(categories: categories), planning: .init(budgets: [plan]))
    }
}
