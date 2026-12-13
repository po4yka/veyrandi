import Foundation

extension LedgerCommandWorkingRead {
    mutating func acceptInvestmentTrade(_ value: ReviewedInvestmentTrade, at instant: Date) throws {
        try value.requireCurrentDay(at: instant)
        let read = try FinancialEngineRead(ledger: sourceBook, basis: value.basis)
        let projection = try InvestmentTradeProjection.evaluate(value, read: read)
        let position = try AssetPosition(
            id: value.source.position.id,
            metadata: revisionRules.rebasedMetadata(
                value.source.position.metadata, previous: value.source.position.metadata, at: instant),
            asset: value.source.position.asset, account: value.source.position.account,
            basis: value.source.position.basis, includedInNetWorth: value.source.position.includedInNetWorth,
            image: value.source.position.image)
        let accepted = try InvestmentHoldingPlan(
            position: position, costCurrency: projection.holding.costCurrency,
            records: rebasedTradeRecords(projection.holding.records, review: value, at: instant))
        events.append(try revisionRules.rebasedEvent(value.event, previous: nil, at: instant))
        holdings.upsert(accepted, id: \.position.id)
    }
    private func rebasedTradeRecords(
        _ records: InvestmentHoldingRecords, review: ReviewedInvestmentTrade, at instant: Date
    ) throws -> InvestmentHoldingRecords {
        let trade = review.trade; let movement = review.movement
        let acceptedTrade = try Trade(
            id: trade.id, metadata: revisionRules.rebasedMetadata(trade.metadata, previous: nil, at: instant),
            position: trade.position, cashEvent: trade.cashEvent, terms: trade.terms)
        let acceptedMovement = try AssetMovement(
            id: movement.id, metadata: revisionRules.rebasedMetadata(movement.metadata, previous: nil, at: instant),
            position: movement.position, definition: movement.definition)
        let lots = try records.lots.map { lot in
            guard lot.id == review.acquisitionLotID else { return lot }
            return try CostLot(
                id: lot.id, metadata: revisionRules.rebasedMetadata(lot.metadata, previous: nil, at: instant),
                position: lot.position,
                basis: lot.basis)
        }
        let disposals = try records.disposals.map { row in
            guard row.trade.id == trade.id else { return row }
            return try LotDisposal(
                id: row.id, metadata: revisionRules.rebasedMetadata(row.metadata, previous: nil, at: instant),
                lot: row.lot,
                trade: row.trade, quantity: row.quantity)
        }
        return .init(
            movements: records.movements.map { $0.id == movement.id ? acceptedMovement : $0 }, lots: lots,
            trades: records.trades.map { $0.id == trade.id ? acceptedTrade : $0 }, disposals: disposals,
            acquisitionTrades: records.acquisitionTrades, cashSelections: records.cashSelections,
            corporateLots: records.corporateLots, movementCosts: records.movementCosts,
            basisTreatments: records.basisTreatments, adjustmentCosts: records.adjustmentCosts)
    }
}
