import Foundation

public enum LedgerDateBasis: String, CaseIterable, Hashable, Sendable {
    case financial, eventLocal, bankBooking, bankValue
}

public struct ReconciliationBasis: Hashable, Sendable {
    public let accountUnit: ScopedReference<AccountUnit>
    public let cutoff: FinancialDate
    public let statement: Money
    public let ledger: Money
    public let ledgerGeneration: Revision

    public init(
        unit: AccountUnit, cutoff: FinancialDate, statement: Money, ledger: Money, ledgerGeneration: Revision
    ) throws {
        try statement.require(currency: unit.currency)
        try ledger.require(currency: unit.currency)
        try statement.requireEntryPrecision()
        try ledger.requireEntryPrecision()
        accountUnit = .init(spaceID: unit.metadata.spaceID, id: unit.id)
        self.cutoff = cutoff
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

extension Reconciliation {
    func targets(in space: SpaceID) throws -> [LedgerEntityReference] {
        try metadata.require(spaceID: space)
        return [.reconciliation(.init(spaceID: space, id: id))] + (adjustment.map { [.event($0)] } ?? [])
    }
}

extension LedgerCommandWorkingRead {
    mutating func acceptReconciliation(_ record: Reconciliation, at instant: Date) throws {
        guard record.metadata.state.isActive, !reconciliations.contains(where: { $0.id == record.id }) else {
            throw DomainValidationError.conflict
        }
        let event = try sourceBook.reconciliationAdjustment(record, at: instant)
        guard event?.id == record.adjustment?.id else {
            throw DomainValidationError.invalidValue("reconciliation adjustment")
        }
        if let event {
            guard !events.contains(where: { $0.id == event.id }) else { throw DomainValidationError.conflict }
            try updateEvent(event, at: instant)
        }
        let stamped = try rebasedMetadata(record.metadata, previous: nil, at: instant)
        reconciliations.append(
            try .init(id: record.id, metadata: stamped, basis: record.basis, adjustment: record.adjustment))
    }
}

extension LedgerBook {
    func validateReconciliations() throws {
        guard !reconciliations.isEmpty else { return }
        guard !reconciliations.isEmpty else { return }
        try PlanningValidation.unique(reconciliations.map(\.id))
        try PlanningValidation.unique(reconciliations.compactMap(\.adjustment))
        let unitIndex = Dictionary(uniqueKeysWithValues: units.map { ($0.id, $0) })
        let eventIDs = Set(events.map(\.id)).union(execution.purgedEventIDs)
        for record in reconciliations {
            try record.metadata.require(spaceID: spaceID)
            guard let unit = unitIndex[record.accountUnit.id] else {
                throw DomainValidationError.missingReference("reconciliation unit")
            }
            try record.ledger.require(currency: unit.currency)
            if let adjustment = record.adjustment, !eventIDs.contains(adjustment.id) {
                throw DomainValidationError.missingReference("reconciliation adjustment")
            }
            guard try record.difference.isZero == (record.adjustment == nil) else {
                throw DomainValidationError.invalidValue("reconciliation adjustment")
            }
        }
    }
}
