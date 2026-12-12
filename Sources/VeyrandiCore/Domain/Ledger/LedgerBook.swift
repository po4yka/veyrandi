public struct LedgerBook: Hashable, Sendable {
    public let spaceID: SpaceID
    public let generation: Revision
    public let accounts: [Account]
    public let units: [AccountUnit]
    public let openings: [AccountOpening]
    public let eventRows: LedgerPages<LedgerEvent>
    public var events: [LedgerEvent] { eventRows.array }
    public let reconciliations: [Reconciliation]
    public let catalog: LedgerCatalog
    public let planning: PlanningCatalog
    public let capital: LedgerCapitalCatalog
    let index: LedgerBookIndex
    var amountBounds = LedgerAmountBounds()
    public let execution: LedgerExecutionState
    public var journal: [LedgerCommandRecord] { execution.journal }
    public var trash: [LedgerTrashEntry] { execution.trash }
    public var revisions: [RevisionRecord] { execution.revisions }

    public init(
        spaceID: SpaceID, generation: Revision = .initial, accounts: [Account] = [],
        units: [AccountUnit] = [], openings: [AccountOpening] = [], events: [LedgerEvent] = [],
        reconciliations: [Reconciliation] = [], catalog: LedgerCatalog = .init(), planning: PlanningCatalog = .init(),
        capital: LedgerCapitalCatalog = .init(),
        execution: LedgerExecutionState = .init()
    ) throws {
        self.spaceID = spaceID
        self.generation = generation
        self.accounts = accounts
        self.units = units
        self.openings = openings
        eventRows = LedgerPages(events)
        self.reconciliations = reconciliations
        self.catalog = catalog
        self.planning = planning
        self.capital = capital
        self.execution = execution
        index = Self.makeIndex(events: events, execution: execution)
        for account in accounts { try account.metadata.require(spaceID: spaceID) }
        let accountIDs = Set(accounts.map(\.id))
        for unit in units {
            try unit.metadata.require(spaceID: spaceID)
            guard accountIDs.contains(unit.account.id) else {
                throw DomainValidationError.missingReference("unit account")
            }
        }
        for opening in openings { try opening.metadata.require(spaceID: spaceID) }
        for event in events { try event.metadata.require(spaceID: spaceID) }
        amountBounds = try validateRead()
    }

    public func balance(
        for unit: ScopedReference<AccountUnit>, asOf cutoff: FinancialDate
    ) throws -> LedgerUnitBalance {
        try unit.require(spaceID: spaceID)
        guard units.contains(where: { $0.id == unit.id }) else {
            throw DomainValidationError.missingReference("balance unit")
        }
        guard let opening = openings.first(where: { $0.accountUnit == unit && $0.metadata.state.hasFinancialEffect })
        else {
            return LedgerUnitBalance(unit: unit, cutoff: cutoff, basis: .unavailableOpening, deficit: nil)
        }
        let basis = try LedgerBalance.asOf(cutoff, opening: opening, events: events)
        let deficit: Money?
        if case .anchored(let money) = basis {
            deficit = money.isNegative ? money.negated() : Money(.zero, currency: money.currency)
        } else {
            deficit = nil
        }
        return LedgerUnitBalance(unit: unit, cutoff: cutoff, basis: basis, deficit: deficit)
    }

    public func balances(asOf cutoff: FinancialDate) throws -> [LedgerUnitBalance] {
        guard Set(events.map(\.id)).count == events.count else { throw DomainValidationError.duplicateIdentity }
        var openingByUnit: [ScopedReference<AccountUnit>: AccountOpening] = [:]
        for opening in openings where opening.metadata.state.hasFinancialEffect {
            if openingByUnit[opening.accountUnit] == nil { openingByUnit[opening.accountUnit] = opening }
        }
        var totals: [ScopedReference<AccountUnit>: Money] = [:]
        for (unit, opening) in openingByUnit where cutoff >= opening.date { totals[unit] = opening.amount }
        for event in events {
            try event.metadata.require(spaceID: spaceID)
            if case .trashed = event.metadata.state { continue }
            for movement in event.movements {
                guard let opening = openingByUnit[movement.accountUnit], let total = totals[movement.accountUnit],
                    event.dates.financialDate >= opening.date, event.dates.financialDate <= cutoff
                else { continue }
                totals[movement.accountUnit] = try total.adding(movement.amount)
            }
        }
        return units.map { unit in
            let reference = ScopedReference<AccountUnit>(spaceID: spaceID, id: unit.id)
            guard let opening = openingByUnit[reference] else {
                return LedgerUnitBalance(unit: reference, cutoff: cutoff, basis: .unavailableOpening, deficit: nil)
            }
            guard cutoff >= opening.date, let money = totals[reference] else {
                return LedgerUnitBalance(unit: reference, cutoff: cutoff, basis: .unknownBeforeOpening, deficit: nil)
            }
            let deficit = money.isNegative ? money.negated() : Money(.zero, currency: money.currency)
            return LedgerUnitBalance(unit: reference, cutoff: cutoff, basis: .anchored(money), deficit: deficit)
        }
    }
}

public struct LedgerUnitBalance: Hashable, Sendable {
    public let unit: ScopedReference<AccountUnit>
    public let cutoff: FinancialDate
    public let basis: BalanceBasis
    public let deficit: Money?
}
