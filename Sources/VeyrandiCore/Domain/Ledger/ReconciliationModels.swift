public enum LedgerDateBasis: String, CaseIterable, Hashable, Sendable {
    case financial, eventLocal, bankBooking, bankValue
}

public struct ReconciliationBasis: Hashable, Sendable {
    public let accountUnit: ScopedReference<AccountUnit>
    public let cutoff: FinancialDate
    public let dateBasis: LedgerDateBasis
    public let statement: Money
    public let ledger: Money
    /// The book generation that produced `ledger`; a changed book makes the comparison stale.
    public let ledgerGeneration: Revision

    public init(
        unit: AccountUnit, cutoff: FinancialDate, statement: Money, ledger: Money, ledgerGeneration: Revision,
        dateBasis: LedgerDateBasis = .financial
    ) throws {
        guard dateBasis == .financial else { throw DomainValidationError.invalidValue("reconciliation date basis") }
        try statement.require(currency: unit.currency)
        try ledger.require(currency: unit.currency)
        try statement.requireEntryPrecision()
        try ledger.requireEntryPrecision()
        accountUnit = .init(spaceID: unit.metadata.spaceID, id: unit.id)
        self.cutoff = cutoff
        self.dateBasis = dateBasis
        self.statement = statement
        self.ledger = ledger
        self.ledgerGeneration = ledgerGeneration
    }
}

public struct Reconciliation: Hashable, DomainEntity {
    public static let stableTag = "Reconciliation"
    public let id: EntityID<Reconciliation>
    public let metadata: RecordMetadata
    public let basis: ReconciliationBasis
    public let adjustment: ScopedReference<LedgerEvent>?
    public var accountUnit: ScopedReference<AccountUnit> { basis.accountUnit }
    public var cutoff: FinancialDate { basis.cutoff }
    public var statement: Money { basis.statement }
    public var ledger: Money { basis.ledger }
    public var difference: Money { get throws { try statement.subtracting(ledger) } }

    public init(
        id: EntityID<Reconciliation> = .init(), metadata: RecordMetadata,
        basis: ReconciliationBasis, adjustment: ScopedReference<LedgerEvent>? = nil
    ) throws {
        try basis.accountUnit.require(spaceID: metadata.spaceID)
        try adjustment?.require(spaceID: metadata.spaceID)
        if adjustment != nil, try basis.statement.subtracting(basis.ledger).isZero {
            throw DomainValidationError.invalidValue("reconciliation adjustment")
        }
        self.id = id
        self.metadata = metadata
        self.basis = basis
        self.adjustment = adjustment
    }
}
