import Foundation
public import VeyrandiCore

extension NativeDataRetainedInputs {
    func excludingPurgedEvents(in book: LedgerBook) -> Self {
        let ids = book.execution.purgedEventIDs
        guard !ids.isEmpty else { return self }
        let kept = drafts.filter { draft in
            !ids.contains(draft.eventID)
                && ![draft.original, draft.repeatedEvent].compactMap { $0 }.contains {
                    ids.contains($0.id)
                }
        }
        return .init(
            drafts: kept, analysis: analysis,
            commandReviews: commandReviews.filter { review in
                !book.execution.purgedOperationIDs.contains(review.operationID)
                    && !review.command.operations.contains { operation in
                        if case .event(let event) = operation { return ids.contains(event.id) }
                        return false
                    }
            },
            planningDrafts: planningDrafts,
            local: .init(
                cancelledCommands: cancelledCommands, overview: overview, purchases: purchases, life: life))
    }
}

extension NativeDataDeliveryHistory {
    func excludingEvents(_ removed: [SpaceID: Set<EntityID<LedgerEvent>>]) throws -> Self {
        let clean = try facts.map { read in
            guard let ids = removed[read.basis.spaceID], !ids.isEmpty else { return read }
            return try FinancialEngineRead(ledger: read.ledger.redactingHistoricalEvents(ids), basis: read.basis)
        }
        return try .init(identity: identity, facts: clean, output: output, lifecycle: lifecycle)
    }
}

public extension NativeDataOriginalSource {
    func excludingHistoricalDeliveryEvents(_ removed: [SpaceID: Set<EntityID<LedgerEvent>>]) throws -> Self {
        let clean = try deliveryHistory.map { try $0.excludingEvents(removed) }
        guard clean != deliveryHistory else { return self }
        return try .init(
            context: .init(
                archiveID: archiveID, capturedAt: capturedAt,
                connectorBindings: connectorBindings, eventBindings: eventBindings),
            book: .init(source: source, connectors: connectors, inputs: inputs), preferences: preferences,
            evidence: .init(protectedRestores: protectedRestores, deliveryHistory: clean))
    }

    func excludingDestinationEvents(_ removed: Set<EntityID<LedgerEvent>>) throws -> Self {
        let ids = Set(
            eventBindings.compactMap { original, destination in
                removed.contains(.init(destination)) ? EntityID<LedgerEvent>(original) : nil
            })
        guard !ids.isEmpty else { return self }
        let ledger = try source.ledger.redactingHistoricalEvents(ids)
        let read = try FinancialEngineRead(ledger: ledger, basis: source.basis)
        let retained = eventBindings.filter { !ids.contains(.init($0.key)) }
        return try .init(
            context: .init(
                archiveID: archiveID, capturedAt: capturedAt,
                connectorBindings: connectorBindings, eventBindings: retained),
            book: .init(source: read, connectors: connectors, inputs: inputs.excludingPurgedEvents(in: ledger)),
            preferences: preferences,
            evidence: .init(
                protectedRestores: protectedRestores,
                deliveryHistory: deliveryHistory.map { try $0.excludingEvents([read.basis.spaceID: ids]) }))
    }
}
