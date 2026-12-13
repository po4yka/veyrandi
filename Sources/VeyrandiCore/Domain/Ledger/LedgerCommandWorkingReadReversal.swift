import Foundation

extension LedgerCommandWorkingRead {
    mutating func acceptInvestmentReversal(
        _ value: ReviewedInvestmentReversal, command: ScopedReference<CommandReceipt>, at instant: Date
    ) throws {
        try value.requireCurrentDay(at: instant)
        guard sourceBook.generation == value.basis.storeGeneration, sourceBook.spaceID == value.basis.spaceID else {
            throw DomainValidationError.conflict
        }
        let read = try FinancialEngineRead(ledger: sourceBook, basis: value.basis)
        let projection = try InvestmentReversalHistory.removal(value, book: read.investments, at: instant)
        let source = value.source.position
        let position = try AssetPosition(
            id: source.id,
            metadata: revisionRules.rebasedMetadata(source.metadata, previous: source.metadata, at: instant),
            asset: source.asset, account: source.account, basis: source.basis,
            includedInNetWorth: source.includedInNetWorth, image: source.image)
        holdings.upsert(
            try .init(
                position: position, costCurrency: projection.holding.costCurrency,
                records: projection.holding.records),
            id: \.position.id)
        let group = try TrashGroup(
            id: .init(command.id.rawValue), metadata: RecordMetadata(spaceID: spaceID, createdAt: instant),
            members: Set(LedgerEntityReference.owned(by: projection.event)), removedAt: instant, removalCommand: command
        )
        events.upsert(projection.removedEvent, id: \.id)
        trash.append(try LedgerTrashEntry(group: group, priorEvents: [projection.event]))
    }

    func requireRestorableOutsideInvestments(_ entry: LedgerTrashEntry) throws {
        let ids = Set(entry.priorEvents.map(\.id))
        let tradeCash = holdings.contains { plan in plan.records.trades.contains { ids.contains($0.cashEvent.id) } }
        let distributionCash = assets.contains { asset in
            asset.actions.contains { action in
                guard case .positionDistribution(_, _, let cash) = action.kind else { return false }
                return ids.contains(cash.id)
            }
        }
        guard !tradeCash, !distributionCash else {
            throw DomainValidationError.invalidState("investment cash requires reviewed command")
        }
    }

    mutating func acceptInvestmentActionReversal(
        _ value: ReviewedInvestmentActionReversal, command: ScopedReference<CommandReceipt>, at instant: Date
    ) throws {
        try value.requireCurrentDay(at: instant)
        guard sourceBook.generation == value.basis.storeGeneration, sourceBook.spaceID == value.basis.spaceID else {
            throw DomainValidationError.conflict
        }
        let read = try FinancialEngineRead(ledger: sourceBook, basis: value.basis)
        let removal = try InvestmentActionReversalHistory.removal(value, book: read.investments, at: instant)
        let source = value.source.position
        let position = try AssetPosition(
            id: source.id,
            metadata: revisionRules.rebasedMetadata(source.metadata, previous: source.metadata, at: instant),
            asset: source.asset, account: source.account, basis: source.basis,
            includedInNetWorth: source.includedInNetWorth, image: source.image)
        holdings.upsert(
            try .init(position: position, costCurrency: removal.holding.costCurrency, records: removal.holding.records),
            id: \.position.id)
        let old = removal.asset.asset
        let asset = Asset(
            id: old.id, metadata: try revisionRules.rebasedMetadata(old.metadata, previous: old.metadata, at: instant),
            definition: old.definition)
        assets.upsert(try removal.asset.replacing(asset: asset, actions: removal.asset.actions), id: \.asset.id)
        guard let event = removal.event, let removedEvent = removal.removedEvent else { return }
        let group = try TrashGroup(
            id: .init(command.id.rawValue), metadata: RecordMetadata(spaceID: spaceID, createdAt: instant),
            members: Set(LedgerEntityReference.owned(by: event)), removedAt: instant, removalCommand: command)
        events.upsert(removedEvent, id: \.id)
        trash.append(try LedgerTrashEntry(group: group, priorEvents: [event]))
    }
}

extension LedgerCommandWorkingRead {
    mutating func acceptInvestmentAction(_ value: ReviewedInvestmentAction, at instant: Date) throws {
        try value.requireCurrentDay(at: instant)
        let read = try FinancialEngineRead(ledger: sourceBook, basis: value.basis)
        _ = try InvestmentActionProjection.evaluate(value, read: read, at: instant)
        let source = value.source.position
        let position = try AssetPosition(
            id: source.id,
            metadata: revisionRules.rebasedMetadata(source.metadata, previous: source.metadata, at: instant),
            asset: source.asset, account: source.account, basis: source.basis,
            includedInNetWorth: source.includedInNetWorth, image: source.image)
        let holding = try value.acceptedHolding
        holdings.upsert(
            try .init(
                position: position, costCurrency: holding.costCurrency,
                records: rebasedRecords(holding, value, instant)),
            id: \.position.id)
        let action = try CorporateAction(
            id: value.action.id,
            metadata: revisionRules.rebasedMetadata(value.action.metadata, previous: nil, at: instant),
            asset: value.action.asset, date: value.action.date, kind: value.action.kind)
        let old = value.asset.asset
        let asset = Asset(
            id: old.id, metadata: try revisionRules.rebasedMetadata(old.metadata, previous: old.metadata, at: instant),
            definition: old.definition)
        assets.upsert(try value.asset.replacing(asset: asset, actions: value.asset.actions + [action]), id: \.asset.id)
        if let event = value.event { events.append(try revisionRules.rebasedEvent(event, previous: nil, at: instant)) }
    }
    private func rebasedRecords(
        _ holding: InvestmentHoldingPlan, _ value: ReviewedInvestmentAction, _ instant: Date
    ) throws -> InvestmentHoldingRecords {
        guard let added = value.addedLot else { return holding.records }
        let old = holding.records
        let lot = try CostLot(
            id: added.id, metadata: revisionRules.rebasedMetadata(added.metadata, previous: nil, at: instant),
            position: added.position, basis: added.basis)
        return .init(
            movements: old.movements, lots: old.lots.map { $0.id == lot.id ? lot : $0 }, trades: old.trades,
            disposals: old.disposals, acquisitionTrades: old.acquisitionTrades, cashSelections: old.cashSelections,
            corporateLots: old.corporateLots, movementCosts: old.movementCosts, basisTreatments: old.basisTreatments,
            adjustmentCosts: old.adjustmentCosts)
    }
}

extension LedgerBook {
    func requireInvestmentActionAlone(_ command: LedgerCommand) throws {
        for case .reviewedInvestmentAction(let review) in command.operations {
            guard command.operations.count == 1, command.detailedHistory, command.reason == review.reason else {
                throw DomainValidationError.invalidValue("investment action requires separate review")
            }
        }
    }
}
