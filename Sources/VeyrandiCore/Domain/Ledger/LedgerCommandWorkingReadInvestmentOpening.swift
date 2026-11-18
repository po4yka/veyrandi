import Foundation

extension LedgerCommandWorkingRead {
    mutating func acceptInvestmentOpening(_ review: ReviewedInvestmentOpening, at instant: Date) throws {
        let read = try FinancialEngineRead(ledger: sourceBook, basis: review.basis)
        let projection = try InvestmentOpeningProjection.evaluate(review, read: read, at: instant)
        let proposed = projection.holding.position
        let position = try AssetPosition(
            id: proposed.id,
            metadata: rebasedMetadata(proposed.metadata, previous: review.source.position.metadata, at: instant),
            asset: proposed.asset, account: proposed.account, basis: proposed.basis,
            includedInNetWorth: proposed.includedInNetWorth, image: proposed.image)
        let records = projection.holding.records
        let lots = try records.lots.map { lot in
            // Reversed trade lots and removed correction lots stay as they are; only the opening lot changes.
            guard records.acquisitionTrades[lot.id] == nil, lot.id == review.openingLotID else { return lot }
            return try CostLot(
                id: lot.id,
                metadata: rebasedMetadata(
                    lot.metadata, previous: review.source.records.openingLot?.metadata, at: instant,
                    state: lot.metadata.state),
                position: lot.position, basis: lot.basis)
        }
        holdings.upsert(
            try .init(
                position: position, costCurrency: review.costCurrency,
                records: .init(
                    movements: records.movements, lots: lots, trades: records.trades, disposals: records.disposals,
                    acquisitionTrades: records.acquisitionTrades, cashSelections: records.cashSelections,
                    movementCosts: records.movementCosts)),
            id: \.position.id)
    }
}
