import Foundation

extension LedgerCommandWorkingRead {
    mutating func updateNoncash(_ value: NoncashPosition, at instant: Date) throws {
        let old = noncash.first { $0.id == value.id }
        if let old {
            guard old.valuations.allSatisfy({ value.valuations.contains($0) }), old.metadata.state.isActive else {
                throw DomainValidationError.invalidState("noncash valuation history")
            }
        }
        noncash.upsert(
            try .init(
                id: value.id,
                metadata: revisionRules.rebasedMetadata(value.metadata, previous: old?.metadata, at: instant),
                definition: value.definition, valuations: value.valuations, archivedOn: value.archivedOn),
            id: \.id)
    }
}

extension LedgerCommandWorkingRead {
    mutating func insertCapitalSnapshot(_ value: CapitalSnapshot, at instant: Date) throws {
        guard !snapshots.contains(where: { $0.id == value.id }) else {
            throw DomainValidationError.invalidState("capital snapshot is retained")
        }
        switch value.origin {
        case .monthEnd:
            guard !snapshots.contains(where: { $0.origin == .monthEnd && $0.date == value.date }) else {
                throw DomainValidationError.duplicateIdentity
            }
        case .imported:
            guard !snapshots.contains(where: { $0.date == value.date }) else {
                throw DomainValidationError.duplicateIdentity
            }
        case .saved: break
        }
        snapshots.append(
            try .init(
                id: value.id, metadata: revisionRules.rebasedMetadata(value.metadata, previous: nil, at: instant),
                date: value.date,
                origin: value.origin, currency: value.currency, assets: value.assets, liabilities: value.liabilities,
                netWorth: value.netWorth, estimates: value.estimates))
    }
}
