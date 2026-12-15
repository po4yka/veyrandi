import Foundation

extension LedgerCommandWorkingRead {
    mutating func removeEvents(
        _ ids: Set<EntityID<LedgerEvent>>, snapshots capital: Set<EntityID<CapitalSnapshot>>,
        command: ScopedReference<CommandReceipt>, at instant: Date
    ) throws {
        let selected = events.filter { ids.contains($0.id) }.sorted {
            $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
        }
        guard selected.count == ids.count else { throw DomainValidationError.missingReference("removed event") }
        guard selected.allSatisfy({ $0.metadata.state.hasFinancialEffect }) else {
            throw DomainValidationError.invalidState("already removed event")
        }
        guard !selected.contains(where: \.isBilateralSide) else {
            throw DomainValidationError.bilateralSideRequiresPairedCommand
        }
        let removed = try removedSnapshots(capital, at: instant)
        let group = try TrashGroup(
            id: .init(command.id.rawValue), metadata: RecordMetadata(spaceID: spaceID, createdAt: instant),
            members: LedgerTrashEntry.members(selected, removed), removedAt: instant, removalCommand: command)
        let updated = try selected.map {
            try revisionRules.rebasedEvent($0, previous: $0, at: instant, state: .trashed(removedAt: instant))
        }
        for event in updated { events.upsert(event, id: \.id) }
        trash.append(try LedgerTrashEntry(group: group, priorEvents: selected, snapshots: removed))
    }

    mutating func restoreEvents(_ id: EntityID<TrashGroup>, at instant: Date) throws {
        guard let entry = trash.first(where: { $0.group.id == id }) else {
            throw DomainValidationError.missingReference("trash group")
        }
        guard !entry.priorEvents.contains(where: \.isBilateralSide) else {
            throw DomainValidationError.bilateralSideRequiresPairedCommand
        }
        try requireRestorableOutsideInvestments(entry)
        try requireRestorableOutsideDebts(entry)
        let ids = Set(entry.priorEvents.map(\.id))
        let currentEvents = events.filter { ids.contains($0.id) }
        try entry.group.requireRestorable(
            at: instant, availableMembers: LedgerTrashEntry.members(currentEvents, entry.snapshots))
        try restoreSnapshots(entry.snapshots, at: instant)
        var restored: [LedgerEvent] = []
        for prior in entry.priorEvents {
            guard let current = currentEvents.first(where: { $0.id == prior.id }) else {
                throw DomainValidationError.missingReference("restored event")
            }
            let expected = try revisionRules.rebasedEvent(
                prior, previous: prior, at: entry.group.removedAt,
                state: .trashed(removedAt: entry.group.removedAt))
            guard current == expected else { throw DomainValidationError.conflict }
            restored.append(try revisionRules.rebasedEvent(prior, previous: current, at: instant))
        }
        for event in restored { events.upsert(event, id: \.id) }
        for event in try DepositReturnCash.reconciled(restored, among: events, units: units) {
            events.upsert(event, id: \.id)
        }
        trash.removeAll { $0.group.id == id }
    }
}

extension DomainValidationError {
    static let bilateralSideRequiresPairedCommand = invalidState("bilateral side requires a paired command")
}

extension LedgerEntityReference {
    static func owned(by event: LedgerEvent) -> [Self] {
        let space = event.metadata.spaceID
        return [.event(.init(spaceID: space, id: event.id))]
            + event.components.map { .component(.init(spaceID: space, id: $0.id)) }
            + event.movements.map { .movement(.init(spaceID: space, id: $0.id)) }
            + event.content.classifications.map { .classification(.init(spaceID: space, id: $0.id)) }
    }
}
