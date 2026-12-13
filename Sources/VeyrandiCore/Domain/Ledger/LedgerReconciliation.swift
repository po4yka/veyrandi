import Foundation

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
        let stamped = try revisionRules.rebasedMetadata(record.metadata, previous: nil, at: instant)
        reconciliations.append(
            try .init(id: record.id, metadata: stamped, basis: record.basis, adjustment: record.adjustment))
    }
}

extension LedgerBook {
    func targets(of record: Reconciliation) throws -> [LedgerEntityReference] {
        try record.metadata.require(spaceID: spaceID)
        let target = LedgerEntityReference.reconciliation(.init(spaceID: spaceID, id: record.id))
        return [target] + (record.adjustment.map { [.event($0)] } ?? [])
    }

    func validateReconciliations() throws {
        guard !reconciliations.isEmpty else { return }
        try DomainValidation.unique(reconciliations.map(\.id))
        try DomainValidation.unique(reconciliations.compactMap(\.adjustment))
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
