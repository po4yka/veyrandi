import VeyrandiCore

/// Builds an expense-limit budget with day-offset periods for budget engine tests.
struct BudgetScenario {
    let fixture: FinancialEngineFixture
    let budget: Budget
    let reference: ScopedReference<Budget>
    var periods: [BudgetPeriod] = []
    var events: [LedgerEvent] = []
    var catalog = LedgerCatalog()
    var rates: [ExchangeRateBasis] = []
    var cutoffOffset = 0

    init(mode: BudgetMode = .expenseLimit) throws {
        fixture = try FinancialEngineFixture()
        budget = try Budget(
            metadata: fixture.metadata, definition: .init(name: "Food", mode: mode, currency: .usd))
        reference = .init(spaceID: fixture.metadata.spaceID, id: budget.id)
    }

    /// Adds a period from `start` to `end` days after the fixture day.
    @discardableResult
    mutating func addPeriod(
        _ start: Int, _ end: Int, limit: String? = nil, rollover: BudgetRollover? = nil
    ) throws -> BudgetPeriod {
        let period = try BudgetPeriod(
            metadata: fixture.metadata, budget: reference,
            definition: .init(
                dates: .init(start: fixture.day.adding(days: start), end: fixture.day.adding(days: end)),
                limit: limit.map { try Money($0, currency: .usd) }, rollover: rollover ?? BudgetRollover()))
        periods.append(period)
        return period
    }

    func rule(
        priority: Int = 0, _ selection: BudgetSelection = .init()
    ) throws -> BudgetRule {
        try BudgetRule(metadata: fixture.metadata, budget: reference, priority: priority, selection: selection)
    }

    func evaluate(
        selection: BudgetCalculationSelection = .init(), retained: BudgetRetainedBasis = .init()
    ) throws -> FinancialCalculationResult<[BudgetPeriodCalculation]> {
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: events, catalog: catalog)
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day.adding(days: cutoffOffset), reportingCurrency: .usd,
            rates: rates)
        return try BudgetEngine.evaluate(
            .init(budget: budget, periods: periods, ledger: ledger, selection: selection, retained: retained),
            context: context, current: fixture.basis)
    }
}
