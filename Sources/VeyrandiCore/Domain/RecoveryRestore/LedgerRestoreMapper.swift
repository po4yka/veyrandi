import Foundation

/// Mutable identity allocation exists only while preparing one immutable reviewed reconstruction.
final class LedgerRestoreMapper {
    let source: SpaceID
    let destination: SpaceID
    var bindings: [EntityPointer: EntityPointer] = [:]
    var units: [EntityID<AccountUnit>: AccountUnit] = [:]

    init(source: SpaceID, destination: SpaceID) {
        self.source = source
        self.destination = destination
    }

    func id<Entity: DomainEntity>(_ value: EntityID<Entity>) -> EntityID<Entity> {
        let reference = ScopedReference<Entity>(spaceID: source, id: value)
        let key = EntityPointer(reference)
        if let existing = bindings[key] { return .init(existing.rawValue) }
        let next = EntityID<Entity>()
        bindings[key] = .init(ScopedReference<Entity>(spaceID: destination, id: next))
        return next
    }

    func reference<Entity: DomainEntity>(_ value: ScopedReference<Entity>) throws -> ScopedReference<Entity> {
        try value.require(spaceID: source)
        return .init(spaceID: destination, id: id(value.id))
    }

    func metadata(_ value: RecordMetadata) throws -> RecordMetadata {
        try value.require(spaceID: source)
        return try .init(
            spaceID: destination, revision: value.revision, createdAt: value.createdAt,
            updatedAt: value.updatedAt, state: value.state)
    }

    func rate(_ value: ExchangeRateBasis) throws -> ExchangeRateBasis {
        try .init(id: id(value.id), pair: value.pair, rate: value.rate, provenance: value.provenance)
    }
}
