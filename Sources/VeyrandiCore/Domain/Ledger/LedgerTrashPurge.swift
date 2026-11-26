public import Foundation

extension LedgerBook {
    public func purgingExpiredTrash(at instant: Date) throws -> LedgerBook {
        let expired = trash.filter { $0.group.purgeAfter <= instant }
        guard !expired.isEmpty else { return self }
        let eventIDs = Set(expired.flatMap { $0.priorEvents.map(\.id) })
        return try redactingEventPayloads(eventIDs, generation: generation.advanced())
    }

    public func redactingHistoricalEvents(_ eventIDs: Set<EntityID<LedgerEvent>>) throws -> LedgerBook {
        guard events.contains(where: { eventIDs.contains($0.id) }) else { return self }
        return try redactingEventPayloads(eventIDs, generation: generation)
    }

    private func redactingEventPayloads(_ eventIDs: Set<EntityID<LedgerEvent>>, generation: Revision) throws
        -> LedgerBook
    {
        let members = Set(events.filter { eventIDs.contains($0.id) }.flatMap(\.ownedReferences))
        let removedUses = planning.uses.filter { use in
            if case .consumed(let component) = use.kind { return members.contains(.component(component)) }
            return false
        }
        let targets = members.union(removedUses.map { .fundingUse(.init(spaceID: spaceID, id: $0.id)) })
        var closed = execution.purgedOperationIDs
        for record in journal {
            if case .committed(let affected) = record.result.outcome, !targets.isDisjoint(with: affected) {
                closed.insert(record.command.identity.operationID)
            }
        }
        for receipt in execution.importedReceipts
        where !targets.isDisjoint(with: receipt.targetBindings.map(\.destination)) {
            closed.insert(receipt.destinationResult.id.rawValue)
        }
        let removedUseIDs = Set(removedUses.map(\.id))
        let remainingPlanning = PlanningCatalog(
            budgets: planning.budgets, targets: planning.targets, goals: planning.goals,
            allocations: planning.allocations,
            uses: planning.uses.filter { !removedUseIDs.contains($0.id) }, subscriptions: planning.subscriptions,
            repeatingPayments: planning.repeatingPayments, reassignments: planning.reassignments)
        return try LedgerBook(
            spaceID: spaceID, generation: generation, accounts: accounts, units: units, openings: openings,
            events: events.filter { !eventIDs.contains($0.id) }, reconciliations: reconciliations, catalog: catalog,
            planning: remainingPlanning, capital: capital,
            execution: .init(
                journal: journal.filter { !closed.contains($0.command.identity.operationID) },
                trash: remainingTrash(after: eventIDs),
                revisions: revisions.filter {
                    !closed.contains($0.command.id.rawValue) && !targets.contains($0.target)
                },
                importedReceipts: execution.importedReceipts.filter {
                    !closed.contains($0.destinationResult.id.rawValue)
                },
                purgedEventIDs: execution.purgedEventIDs.union(eventIDs), purgedOperationIDs: closed))
    }

    private func remainingTrash(after removed: Set<EntityID<LedgerEvent>>) throws -> [LedgerTrashEntry] {
        try trash.compactMap { entry in
            let retained = entry.priorEvents.filter { !removed.contains($0.id) }
            if retained.count == entry.priorEvents.count { return entry }
            guard !retained.isEmpty else { return nil }
            let group = entry.group
            return try .init(
                group: .init(
                    id: group.id, metadata: group.metadata,
                    members: Set(retained.flatMap(\.ownedReferences)), removedAt: group.removedAt,
                    removalCommand: group.removalCommand), priorEvents: retained)
        }
    }
}
