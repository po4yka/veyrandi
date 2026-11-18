import Foundation

extension LedgerCommandWorkingRead {
    /// A record with funding uses or plan links can be removed. The uses and links stay stored; while the record
    /// has no financial effect they do not count and each read shows them as a gap (planning-models: Funding
    /// consumption of a removed or lowered record, Plan links to a removed or lowered record).
    mutating func removeEvents(
        _ ids: Set<EntityID<LedgerEvent>>, command: ScopedReference<CommandResult>, at instant: Date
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
        let group = try TrashGroup(
            id: .init(command.id.rawValue), metadata: RecordMetadata(spaceID: spaceID, createdAt: instant),
            members: Set(selected.flatMap(\.ownedReferences)), removedAt: instant, removalCommand: command)
        let updated = try selected.map {
            try rebasedEvent($0, previous: $0, at: instant, state: .trashed(removedAt: instant))
        }
        for event in updated { events.upsert(event, id: \.id) }
        trash.append(try LedgerTrashEntry(group: group, priorEvents: selected))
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
        try entry.group.requireRestorable(at: instant, availableMembers: Set(currentEvents.flatMap(\.ownedReferences)))
        var restored: [LedgerEvent] = []
        for prior in entry.priorEvents {
            guard let current = currentEvents.first(where: { $0.id == prior.id }) else {
                throw DomainValidationError.missingReference("restored event")
            }
            let expected = try rebasedEvent(
                prior, previous: prior, at: entry.group.removedAt,
                state: .trashed(removedAt: entry.group.removedAt))
            guard current == expected else { throw DomainValidationError.conflict }
            restored.append(try rebasedEvent(prior, previous: current, at: instant))
        }
        for event in restored { events.upsert(event, id: \.id) }
        for event in try DepositReturnCash.reconciled(restored, among: events, units: units) {
            events.upsert(event, id: \.id)
        }
        trash.removeAll { $0.group.id == id }
    }
}

extension DomainValidationError {
    /// No paired command exists yet, so edit, trash and restore of a bilateral side fail closed.
    static let bilateralSideRequiresPairedCommand = invalidState("bilateral side requires a paired command")
}

extension LedgerEvent {
    var isBilateralSide: Bool {
        if case .bilateralSide = content.annotations.transferTopology { return true }
        return false
    }

    var ownedReferences: [LedgerEntityReference] {
        let space = metadata.spaceID
        return [.event(.init(spaceID: space, id: id))]
            + components.map { .component(.init(spaceID: space, id: $0.id)) }
            + movements.map { .movement(.init(spaceID: space, id: $0.id)) }
            + content.classifications.map { .classification(.init(spaceID: space, id: $0.id)) }
    }
}
