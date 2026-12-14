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
    var owners: [LedgerEntityReference: RecordMetadata] = [:]
    let index: LedgerBookIndex
    let expenseLinks: LedgerExpenseLinks
    var amounts = LedgerMonetaryIndex()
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
        expenseLinks = LedgerExpenseLinks(planning: planning, capital: capital)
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
        owners = ownerMetadata()
        amounts = try validateRead()
    }

    public func balance(
        for unit: ScopedReference<AccountUnit>, asOf cutoff: FinancialDate
    ) throws -> LedgerUnitBalance {
        try unit.require(spaceID: spaceID)
        return try amounts.balance(for: unit, asOf: cutoff)
    }

    public func balances(asOf cutoff: FinancialDate) throws -> [LedgerUnitBalance] {
        try units.map { try amounts.balance(for: .init(spaceID: spaceID, id: $0.id), asOf: cutoff) }
    }
}

public struct LedgerUnitBalance: Hashable, Sendable {
    public let unit: ScopedReference<AccountUnit>
    public let cutoff: FinancialDate
    public let basis: BalanceBasis
    public let deficit: Money?
}
