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

extension LedgerEntityReference {
    static func snapshot(_ value: CapitalSnapshot) -> Self {
        .capitalSnapshot(.init(spaceID: value.metadata.spaceID, id: value.id))
    }
}

extension CapitalSnapshot {
    func replacingMetadata(_ value: RecordMetadata) throws -> Self {
        try Self(
            id: id, metadata: value, date: date, origin: origin, currency: currency, assets: assets,
            liabilities: liabilities, netWorth: netWorth, estimates: estimates)
    }
}

extension LedgerCommandWorkingRead {
    mutating func removedSnapshots(
        _ ids: Set<EntityID<CapitalSnapshot>>, at instant: Date
    ) throws -> [CapitalSnapshot] {
        guard !ids.isEmpty else { return [] }
        let selected = snapshots.filter { ids.contains($0.id) && $0.origin == .imported }
        guard selected.count == ids.count else { throw DomainValidationError.missingReference("imported snapshot") }
        snapshots.removeAll { ids.contains($0.id) }
        return try selected.map {
            try $0.replacingMetadata(
                revisionRules.rebasedMetadata(
                    $0.metadata, previous: $0.metadata, at: instant, state: .trashed(removedAt: instant)))
        }
    }

    mutating func restoreSnapshots(_ removed: [CapitalSnapshot], at instant: Date) throws {
        let dates = Set(snapshots.map(\.date))
        for value in removed {
            guard !dates.contains(value.date) else { throw DomainValidationError.conflict }
            snapshots.append(
                try value.replacingMetadata(
                    revisionRules.rebasedMetadata(value.metadata, previous: value.metadata, at: instant, state: .active)
                ))
        }
    }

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
            try value.replacingMetadata(revisionRules.rebasedMetadata(value.metadata, previous: nil, at: instant)))
    }
}
