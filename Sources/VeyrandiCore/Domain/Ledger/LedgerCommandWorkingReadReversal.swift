import Foundation

extension LedgerCommandWorkingRead {
    /// Removes the trade records from the holding and moves the cash event to a trash group of this command.
    mutating func acceptInvestmentReversal(
        _ value: ReviewedInvestmentReversal, command: ScopedReference<CommandResult>, at instant: Date
    ) throws {
        try value.requireCurrentDay(at: instant)
        guard sourceBook.generation == value.basis.storeGeneration, sourceBook.spaceID == value.basis.spaceID else {
            throw DomainValidationError.conflict
        }
        let projection = try InvestmentReversalHistory.removal(value, book: sourceBook, at: instant)
        let source = value.source.position
        let position = try AssetPosition(
            id: source.id, metadata: rebasedMetadata(source.metadata, previous: source.metadata, at: instant),
            asset: source.asset, account: source.account, basis: source.basis)
        holdings.upsert(
            try .init(
                position: position, costCurrency: projection.holding.costCurrency,
                records: projection.holding.records),
            id: \.position.id)
        let group = try TrashGroup(
            id: .init(command.id.rawValue), metadata: RecordMetadata(spaceID: spaceID, createdAt: instant),
            members: Set(projection.event.ownedReferences), removedAt: instant, removalCommand: command)
        events.upsert(projection.removedEvent, id: \.id)
        trash.append(try LedgerTrashEntry(group: group, priorEvents: [projection.event]))
    }

    /// The cash of a reversed trade returns only through a reviewed command, so Trash cannot restore it alone.
    func requireRestorableOutsideInvestments(_ entry: LedgerTrashEntry) throws {
        let ids = Set(entry.priorEvents.map(\.id))
        let tradeCash = holdings.contains { plan in plan.records.trades.contains { ids.contains($0.cashEvent.id) } }
        guard !tradeCash else { throw DomainValidationError.invalidState("investment cash requires reviewed command") }
    }
}
