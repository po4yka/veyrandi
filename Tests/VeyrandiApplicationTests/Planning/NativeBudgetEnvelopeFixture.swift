import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Synthetic data: one EUR bank account "Bank" that opens on 1 August 2026, and a monthly expense-limit budget
/// "Household" for September and October 2026 with the envelopes Groceries 250.00, Eating out 120.00 and
/// Transport 30.00. By 24 September, Groceries spent 243.10, Eating out 168.40, and Coffee (no envelope) 12.50.
struct NativeBudgetEnvelopeFixture {
    let space = SpaceID()
    let instant = Date(timeIntervalSince1970: 1_790_208_000)
    let device = UUID()
    let storeID = UUID()
    let principal = EntityID<LocalIdentity>()
    let metadata: RecordMetadata
    let account: Account
    let unit: AccountUnit
    let groceries: VeyrandiCore.Category
    let eatingOut: VeyrandiCore.Category
    let transport: VeyrandiCore.Category
    let coffee: VeyrandiCore.Category
    let salary: VeyrandiCore.Category
    let budget: Budget
    let today: FinancialDate

    init() throws {
        metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        account = try Account(metadata: metadata, name: "Bank", type: .bank)
        unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        groceries = try .init(metadata: metadata, name: "Groceries", color: .housing)
        eatingOut = try .init(metadata: metadata, name: "Eating out", color: .housing)
        transport = try .init(metadata: metadata, name: "Transport", color: .housing)
        coffee = try .init(metadata: metadata, name: "Coffee", color: .housing)
        salary = try .init(metadata: metadata, name: "Salary", applicability: .income, color: .housing)
        budget = Budget(
            metadata: metadata, definition: try .init(name: "Household", mode: .expenseLimit, currency: .eur))
        today = try FinancialDate(year: 2026, month: 9, day: 24)
    }

    var owner: ScopedReference<Budget> { .init(spaceID: space, id: budget.id) }
    var categories: [VeyrandiCore.Category] { [groceries, eatingOut, transport, coffee, salary] }

    func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }
    func day(_ month: Int, _ day: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: month, day: day) }

    func schedule(limit: String) throws -> BudgetSchedule {
        try BudgetSchedule(
            anchor: day(9, 1), cycle: .months(1), horizon: .init(start: day(9, 1), end: day(10, 31)),
            limit: eur(limit), rollover: .init())
    }

    func envelope(_ category: VeyrandiCore.Category, _ limit: String, rank: Int) throws -> BudgetRule {
        try BudgetRule(
            metadata: metadata, budget: owner, rank: rank,
            selection: .init(categories: [.init(spaceID: space, id: category.id)]), limit: eur(limit))
    }

    /// The budget with the three envelopes. `moves` receives the plan without moves.
    func plan(moves: (BudgetPlan) throws -> [BudgetLimitMove] = { _ in [] }) throws -> BudgetPlan {
        let rules = [
            try envelope(groceries, "250", rank: 0), try envelope(eatingOut, "120", rank: 1),
            try envelope(transport, "30", rank: 2),
        ]
        let base = try BudgetPlan.make(budget: budget, schedule: schedule(limit: "400"), rules: rules)
        return try BudgetPlan(
            budget: budget, schedule: base.schedule, periods: base.periods, rules: base.rules,
            limitMoves: moves(base))
    }

    func september(_ plan: BudgetPlan) throws -> BudgetPeriod {
        let start = try day(9, 1)
        return try #require(plan.periods.first { $0.definition.dates.start == start })
    }

    func rule(_ plan: BudgetPlan, _ category: VeyrandiCore.Category) throws -> BudgetRule {
        try #require(plan.rules.first { $0.selection.categories.contains { $0.id == category.id } })
    }

    func move(
        _ plan: BudgetPlan, from source: VeyrandiCore.Category, to destination: VeyrandiCore.Category, _ amount: String
    ) throws -> BudgetLimitMove {
        try BudgetLimitMove(
            metadata: metadata, budget: owner, period: september(plan).id, source: rule(plan, source).id,
            destination: rule(plan, destination).id, money: eur(amount))
    }

    /// A categorized expense, or with `.income` an incoming income, of EUR `amount` on 2026-`month`-`day`.
    func event(
        _ amount: String, _ category: VeyrandiCore.Category, _ month: Int = 9, _ day: Int = 10,
        purpose: ComponentPurpose = .expense
    ) throws -> LedgerEvent {
        let money = try eur(amount)
        let component = try EventComponent(metadata: metadata, purpose: purpose, amount: money)
        let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let split = try ClassificationSplit(
            metadata: metadata, component: reference, amount: money, category: .init(spaceID: space, id: category.id))
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: unit, amount: purpose == .income ? money : money.negated())
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: self.day(month, day), recordedAt: instant),
            content: .init(components: [component], movements: [movement], classifications: [split]))
    }

    /// The September spending of the scenario.
    func spending() throws -> [LedgerEvent] {
        [
            try event("243.10", groceries, 9, 5), try event("168.40", eatingOut, 9, 10),
            try event("12.50", coffee, 9, 12),
        ]
    }

    func book(
        _ plans: [BudgetPlan], events: [LedgerEvent]? = nil, opening: String = "1000"
    ) throws -> LedgerBook {
        let start = try AccountOpening(metadata: metadata, unit: unit, amount: eur(opening), date: day(8, 1))
        return try LedgerBook(
            spaceID: space, accounts: [account], units: [unit], openings: [start], events: events ?? spending(),
            catalog: .init(categories: categories), planning: .init(budgets: plans))
    }

    func read(_ book: LedgerBook) throws -> FinancialEngineRead {
        try .init(
            ledger: book,
            basis: .init(
                spaceID: space, principal: principal, storeID: storeID, storeGeneration: book.generation,
                accessRevision: .init(spaceID: space, generation: .initial)))
    }

    /// Applies `prepared` and returns the read of the result.
    func applying(
        _ prepared: NativeBudgetPrepared, to read: FinancialEngineRead, at instant: Date
    ) throws -> FinancialEngineRead {
        try self.read(read.ledger.applying(prepared.command, at: instant).book)
    }
}
