import Foundation

struct LedgerRevisionRules {
    let spaceID: SpaceID
    let units: [AccountUnit]
    let agentCommand: Bool

    func rebasedMetadata(
        _ value: RecordMetadata, previous: RecordMetadata?, at instant: Date, state: LifecycleState? = nil
    ) throws -> RecordMetadata {
        if state == nil, !value.state.hasFinancialEffect {
            throw DomainValidationError.invalidState("direct removed record")
        }
        let revision = try previous.map { try $0.revision.advanced() } ?? .initial
        let createdAt = previous?.createdAt ?? value.createdAt
        let updatedAt = max(instant, previous?.updatedAt ?? value.updatedAt)
        return try RecordMetadata(
            spaceID: spaceID, revision: revision, createdAt: createdAt,
            updatedAt: updatedAt, state: state ?? value.state)
    }

    func rebasedEvent(
        _ value: LedgerEvent, previous: LedgerEvent?, at instant: Date, state: LifecycleState? = nil
    ) throws -> LedgerEvent {
        let metadata = try rebasedMetadata(value.metadata, previous: previous?.metadata, at: instant, state: state)
        let components = try value.components.map { part in
            try EventComponent(
                id: part.id,
                metadata: rebasedMetadata(
                    part.metadata, previous: previous?.components.first { $0.id == part.id }?.metadata,
                    at: instant, state: state), purpose: part.purpose, amount: part.amount,
                counterparty: part.counterparty)
        }
        let movements = try value.movements.map { movement in
            guard let unit = units.first(where: { $0.id == movement.accountUnit.id }) else {
                throw DomainValidationError.missingReference("movement unit")
            }
            return try AccountMovement(
                id: movement.id,
                metadata: rebasedMetadata(
                    movement.metadata, previous: previous?.movements.first { $0.id == movement.id }?.metadata,
                    at: instant, state: state), component: movement.component, unit: unit, amount: movement.amount)
        }
        let classifications = try value.content.classifications.map { split in
            try ClassificationSplit(
                id: split.id,
                metadata: rebasedMetadata(
                    split.metadata, previous: previous?.content.classifications.first { $0.id == split.id }?.metadata,
                    at: instant, state: state), component: split.component, amount: split.amount,
                category: split.category, note: split.note)
        }
        var origin = value.origin
        if let previous {
            origin = agentCommand ? previous.origin : try previous.originAfterEdit(to: value)
        }
        return try LedgerEvent(
            id: value.id, metadata: metadata, dates: value.dates,
            content: .init(
                components: components, movements: movements, classifications: classifications,
                tagLinks: value.content.tagLinks, annotations: value.content.annotations),
            bankImportRow: previous?.bankImportRow ?? value.bankImportRow, origin: origin)
    }
}
