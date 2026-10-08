import VeyrandiCore

/// Builds a cash-assignment budget with one period and one funding target for budget tests.
struct BudgetCashFundingFixture {
    let fixture: FinancialEngineFixture
    let target: FundingTarget
    let targetReference: ScopedReference<FundingTarget>
    var extraTargets: [FundingTarget] = []
    var allocations: [FundingAllocation] = []
    var uses: [FundingUse] = []
    var reassignments: [FundingReassignment] = []
    var ledgerEvents: [LedgerEvent] = []
    var extraAccounts: [Account] = []
    var extraUnits: [AccountUnit] = []
    var extraOpenings: [AccountOpening] = []
    var rates: [ExchangeRateBasis] = []
    var mode: BudgetMode = .cashAssignment
    var limit: Money?
    var rollover: RolloverMode = .none

    init(purpose: FundingPurpose = .envelope) throws {
        fixture = try FinancialEngineFixture()
        target = try FundingTarget(
            metadata: fixture.metadata, name: "Envelope", definition: .init(purpose: purpose))
        targetReference = .init(spaceID: fixture.metadata.spaceID, id: target.id)
    }

    func allocation(
        _ amount: String, period: FinancialDateRange? = nil, source: FundingSource = .pool
    ) throws -> FundingAllocation {
        try FundingAllocation(
            metadata: fixture.metadata, target: targetReference,
            assignment: .init(money: Money(amount, currency: .usd), source: source), period: period)
    }

    /// Adds an account unit; a nil opening amount leaves its balance unanchored.
    mutating func addUnit(currency: Currency, opening amount: String?) throws -> AccountUnit {
        let account = try Account(metadata: fixture.metadata, name: "Extra \(currency.code)", type: .bank)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: account.id),
            currency: currency)
        extraAccounts.append(account)
        extraUnits.append(unit)
        if let amount {
            extraOpenings.append(
                try AccountOpening(
                    metadata: fixture.metadata, unit: unit, amount: Money(amount, currency: currency),
                    date: fixture.day))
        }
        return unit
    }

    func use(_ allocation: FundingAllocation, _ amount: String, kind: FundingUseKind) throws -> FundingUse {
        try FundingUse(
            metadata: fixture.metadata, allocation: .init(spaceID: fixture.metadata.spaceID, id: allocation.id),
            money: Money(amount, currency: .usd), kind: kind)
    }

    /// Moves part of an allocation to another target, with the destination allocation the engine requires.
    mutating func reassign(_ allocation: FundingAllocation, _ amount: String, to destination: FundingTarget) throws {
        let reference = ScopedReference<FundingTarget>(spaceID: fixture.metadata.spaceID, id: destination.id)
        let moved = try FundingAllocation(
            metadata: fixture.metadata, target: reference,
            assignment: .init(money: Money(amount, currency: .usd)))
        let reassigned = try use(allocation, amount, kind: .reassigned(reference, confirmedProtectedRelease: false))
        extraTargets.append(destination)
        allocations.append(moved)
        uses.append(reassigned)
        reassignments.append(FundingReassignment(use: reassigned.id, destination: moved.id))
    }

    func range(_ startDay: Int, _ endDay: Int, month: Int = 10) throws -> FinancialDateRange {
        try FinancialDateRange(
            start: FinancialDate(year: 2026, month: month, day: startDay),
            end: FinancialDate(year: 2026, month: month, day: endDay))
    }

    func evaluate(budgetDates: FinancialDateRange) throws -> FinancialCalculationResult<[BudgetPeriodCalculation]> {
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account] + extraAccounts,
            units: [fixture.unit] + extraUnits, openings: [fixture.opening] + extraOpenings, events: ledgerEvents)
        var records = FundingRecords()
        records.targets = [target] + extraTargets
        records.allocations = allocations
        records.uses = uses
        records.reassignments = reassignments
        records.rates = rates
        let read = try fixture.read(ledger: ledger).fundingRead(
            cutoff: fixture.day, reportingCurrency: .usd, records: records)
        let funding = try FundingEngine.evaluate(read: read, currentReadBasis: fixture.basis)
        let budget = try Budget(
            metadata: fixture.metadata, definition: .init(name: "Envelope", mode: mode, currency: .usd))
        let period = try BudgetPeriod(
            metadata: fixture.metadata, budget: .init(spaceID: fixture.metadata.spaceID, id: budget.id),
            definition: .init(dates: budgetDates, limit: limit, rollover: BudgetRollover(mode: rollover)))
        var retained = BudgetRetainedBasis()
        retained.cashFunding[period.id] = try .init(target: targetReference, funding: funding)
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        return try BudgetEngine.evaluate(
            .init(budget: budget, periods: [period], ledger: ledger, retained: retained),
            context: context, current: fixture.basis)
    }
}

func rational(_ text: String) throws -> ExactRational { ExactRational(try ExactDecimal(text)) }
