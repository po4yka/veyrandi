public import Foundation

extension LedgerBook {
    public func purgingExpiredTrash(at instant: Date) throws -> LedgerBook {
        let expired = trash.filter { $0.group.purgeAfter <= instant }
        guard !expired.isEmpty else { return self }
        let eventIDs = Set(expired.flatMap { $0.priorEvents.map(\.id) })
        return try redactingEventPayloads(
            eventIDs, expired: Set(expired.map(\.group.id)), generation: generation.advanced())
    }

    public func redactingHistoricalEvents(_ eventIDs: Set<EntityID<LedgerEvent>>) throws -> LedgerBook {
        guard events.contains(where: { eventIDs.contains($0.id) }) else { return self }
        return try redactingEventPayloads(eventIDs, generation: generation)
    }

    private func redactingEventPayloads(
        _ eventIDs: Set<EntityID<LedgerEvent>>, expired: Set<EntityID<TrashGroup>> = [], generation: Revision
    ) throws
        -> LedgerBook
    {
        let expiring = events.filter { eventIDs.contains($0.id) }
        let snapshots = trash.filter { expired.contains($0.group.id) }.flatMap(\.snapshots)
        let members = Set(expiring.flatMap(LedgerEntityReference.owned)).union(
            snapshots.map(LedgerEntityReference.snapshot))
        let components = Set(expiring.flatMap(\.components).map(\.id))
        let removedUses = planning.uses.filter { use in
            if case .consumed(let component) = use.kind { return members.contains(.component(component)) }
            return false
        }
        let targets = members.union(removedUses.map { .fundingUse(.init(spaceID: spaceID, id: $0.id)) })
        var closed = execution.purgedOperationIDs
        for record in journal {
            if case .committed(let affected) = record.result.outcome,
                !targets.isDisjoint(with: affected) || record.command.referencesRefundPurchases(components)
            {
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
            events: events.filter { !eventIDs.contains($0.id) }.map { try $0.removingRefundCoverage(of: components) },
            reconciliations: reconciliations, catalog: catalog,
            planning: remainingPlanning, capital: capital,
            execution: .init(
                journal: journal.filter { !closed.contains($0.command.identity.operationID) },
                trash: remainingTrash(after: eventIDs, components: components, expired: expired),
                revisions: revisions.filter {
                    !closed.contains($0.command.id.rawValue) && !targets.contains($0.target)
                },
                importedReceipts: execution.importedReceipts.filter {
                    !closed.contains($0.destinationResult.id.rawValue)
                },
                purgedEventIDs: execution.purgedEventIDs.union(eventIDs), purgedOperationIDs: closed))
    }

    private func remainingTrash(
        after removed: Set<EntityID<LedgerEvent>>, components: Set<EntityID<EventComponent>>,
        expired: Set<EntityID<TrashGroup>>
    )
        throws -> [LedgerTrashEntry]
    {
        try trash.compactMap { entry in
            guard !expired.contains(entry.group.id) else { return nil }
            let retained = try entry.priorEvents.filter { !removed.contains($0.id) }.map {
                try $0.removingRefundCoverage(of: components)
            }
            if retained == entry.priorEvents { return entry }
            guard !retained.isEmpty || !entry.snapshots.isEmpty else { return nil }
            let group = entry.group
            return try .init(
                group: .init(
                    id: group.id, metadata: group.metadata,
                    members: LedgerTrashEntry.members(retained, entry.snapshots), removedAt: group.removedAt,
                    removalCommand: group.removalCommand), priorEvents: retained, snapshots: entry.snapshots)
        }
    }
}

extension LedgerCommand {
    fileprivate func referencesRefundPurchases(_ removed: Set<EntityID<EventComponent>>) -> Bool {
        operations.contains {
            guard case .event(let event) = $0 else { return false }
            return event.content.annotations.refundLinks.contains {
                $0.purchase.map { removed.contains($0.id) } == true
            }
        }
    }
}
