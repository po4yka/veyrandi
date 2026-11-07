import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Synthetic data: one EUR account "Bank" and one USD account "Dollars" that open on 1 August 2026 (EUR 5000.00 and
/// USD 1000.00, unless a test moves the opening), and a monthly expense-limit budget "Food" with two periods, 1 to 30
/// September and 1 to 31 October 2026.
struct NativeBudgetPaceFixture {
    let space = SpaceID()
    let instant = Date(timeIntervalSince1970: 1_790_208_000)
    let metadata: RecordMetadata
    let account: Account
    let unit: AccountUnit
    let dollarAccount: Account
    let dollarUnit: AccountUnit

    init() throws {
        metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        account = try Account(metadata: metadata, name: "Bank", type: .bank)
        unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        dollarAccount = try Account(metadata: metadata, name: "Dollars", type: .bank)
        dollarUnit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: space, id: dollarAccount.id), currency: .usd)
    }

    var accountReference: ScopedReference<Account> { .init(spaceID: space, id: account.id) }

    func day(_ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: month, day: day)
    }

    /// A category in the catalog of the book and its reference.
    struct Named {
        let record: VeyrandiCore.Category
        var reference: ScopedReference<VeyrandiCore.Category> { .init(spaceID: record.metadata.spaceID, id: record.id) }
    }

    func category(_ name: String) throws -> Named {
        Named(
            record: try VeyrandiCore.Category(
                metadata: metadata, name: name, applicability: .expense,
                color: .housing))
    }

    /// The budget with its periods; `rules` are selections that get the ranks 0, 1, and so on.
    func plan(
        limit: String?, rules: [BudgetSelection] = [], rollover: BudgetRollover? = nil
    ) throws -> BudgetPlan {
        let budget = Budget(
            metadata: metadata, definition: try .init(name: "Food", mode: .expenseLimit, currency: .eur))
        let schedule = try schedule(limit: limit, rollover: rollover)
        let made = try BudgetPlan.make(budget: budget, schedule: schedule)
        let reference = ScopedReference<Budget>(spaceID: space, id: budget.id)
        let ranked = try rules.enumerated().map {
            try BudgetRule(metadata: metadata, budget: reference, rank: $0.offset, selection: $0.element)
        }
        return try BudgetPlan(budget: budget, schedule: schedule, periods: made.periods, rules: ranked)
    }

    /// The same budget and periods with another limit, as the book holds them after an edit.
    func edited(_ plan: BudgetPlan, limit: String) throws -> BudgetPlan {
        try BudgetPlan.make(budget: plan.budget, schedule: schedule(limit: limit), retaining: plan)
    }

    /// A budget in the trash: it has no financial effect, so the engine gives it no calculation.
    func inactivePlan(limit: String) throws -> BudgetPlan {
        let removal = instant.addingTimeInterval(100)
        let trashed = try RecordMetadata(
            spaceID: space, createdAt: instant, updatedAt: removal, state: .trashed(removedAt: removal))
        let budget = Budget(metadata: trashed, definition: try .init(name: "Old", mode: .expenseLimit, currency: .eur))
        return try BudgetPlan.make(budget: budget, schedule: schedule(limit: limit))
    }

    private func schedule(limit: String?, rollover: BudgetRollover? = nil) throws -> BudgetSchedule {
        try BudgetSchedule(
            anchor: day(9, 1), cycle: .months(1), horizon: .init(start: day(9, 1), end: day(10, 31)),
            limit: limit.map { try Money($0, currency: .eur) }, rollover: rollover ?? BudgetRollover())
    }

    /// A cash-assignment budget with the same two periods. It has no limit and names a funding target.
    func cashPlan() throws -> BudgetPlan {
        let budget = Budget(
            metadata: metadata, definition: try .init(name: "Cash", mode: .cashAssignment, currency: .eur))
        let schedule = try BudgetSchedule(
            anchor: day(9, 1), cycle: .months(1), horizon: .init(start: day(9, 1), end: day(10, 31)),
            limit: nil, rollover: BudgetRollover())
        return try BudgetPlan.make(
            budget: budget, schedule: schedule, fundingTarget: .init(spaceID: space, id: EntityID()))
    }

    /// The period of `plan` that starts on the first of `month`.
    func period(_ plan: BudgetPlan, _ month: Int) throws -> BudgetPeriod {
        let start = try day(month, 1)
        return try #require(plan.periods.first { $0.definition.dates.start == start })
    }

    /// An outgoing expense, or an incoming refund, of EUR `amount` on `month` and `day` of 2026.
    func expense(
        _ amount: String, _ month: Int, _ day: Int, purpose: ComponentPurpose = .expense
    ) throws -> LedgerEvent {
        try event(amount, month, day, unit: unit, purpose: purpose)
    }

    /// An outgoing expense in `unit`, classified in `category`, on `month` and `day` of 2026.
    func record(
        _ amount: String, unit: AccountUnit, category: Named, _ month: Int, _ day: Int
    ) throws -> LedgerEvent {
        let money = try Money(amount, currency: unit.currency)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: money)
        let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: unit, amount: money.negated())
        let split = try ClassificationSplit(
            metadata: metadata, component: reference, amount: money, category: category.reference)
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: self.day(month, day), recordedAt: instant),
            content: .init(components: [component], movements: [movement], classifications: [split]))
    }

    /// An outgoing expense of USD `amount` on the account "Dollars". A EUR budget has no rate for it.
    func dollarExpense(_ amount: String, _ month: Int, _ day: Int) throws -> LedgerEvent {
        try event(amount, month, day, unit: dollarUnit, purpose: .expense)
    }

    private func event(
        _ amount: String, _ month: Int, _ day: Int, unit: AccountUnit, purpose: ComponentPurpose
    ) throws -> LedgerEvent {
        let money = try Money(amount, currency: unit.currency)
        let component = try EventComponent(metadata: metadata, purpose: purpose, amount: money)
        let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: unit,
            amount: purpose == .refund ? money : money.negated())
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: self.day(month, day), recordedAt: instant),
            content: .init(components: [component], movements: [movement]))
    }

    /// A read of the book with `plan`. The accounts open on `opening`, which is 1 August 2026 by default.
    func read(
        _ plan: BudgetPlan, _ events: [LedgerEvent], categories: [VeyrandiCore.Category] = [],
        opening date: FinancialDate? = nil, others: [BudgetPlan] = []
    ) throws -> FinancialEngineRead {
        let opened = try date ?? day(8, 1)
        let openings = [
            try AccountOpening(metadata: metadata, unit: unit, amount: Money("5000", currency: .eur), date: opened),
            try AccountOpening(
                metadata: metadata, unit: dollarUnit, amount: Money("1000", currency: .usd), date: opened),
        ]
        let book = try LedgerBook(
            spaceID: space, accounts: [account, dollarAccount], units: [unit, dollarUnit], openings: openings,
            events: events, catalog: .init(categories: categories), planning: .init(budgets: [plan] + others))
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: space, principal: EntityID<LocalIdentity>(), storeID: UUID(),
                storeGeneration: book.generation, accessRevision: .init(spaceID: space, generation: .initial)))
    }

    /// The bar of the September period of a budget with `limit`, read on 24 September 2026.
    func bar(limit: String?, expenses: [String]) throws -> NativeBudgetBarShares {
        let budget = try plan(limit: limit)
        return try bar(plan: budget, events: expenses.map { try expense($0, 9, 5) })
    }

    func bar(plan: BudgetPlan, categories: [Named]) throws -> NativeBudgetBarShares {
        try bar(plan: plan, events: [], categories: categories.map(\.record))
    }

    func bar(
        plan: BudgetPlan, events: [LedgerEvent], categories: [VeyrandiCore.Category] = []
    ) throws -> NativeBudgetBarShares {
        let source = try read(plan, events, categories: categories)
        let evaluation = try NativeBudgetAnalysis.evaluate(plan, read: source, cutoff: day(9, 24))
        let september = try period(plan, 9)
        return NativeBudgetBarShares.make(
            plan: plan, calculation: evaluation.calculation.value?.first { $0.period == september.id },
            catalog: source.ledger.catalog)
    }

    /// EUR `amount` as money, for exact comparisons.
    func eur(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }

    /// The money of an exact quantity at display precision.
    func money(_ quantity: ExactQuantity) throws -> Money {
        try NativeBudgetAnalysis.displayAmount(quantity).money
    }
}
