import Foundation

extension LedgerCommandWorkingRead {
    mutating func acceptInvestmentOpening(_ review: ReviewedInvestmentOpening, at instant: Date) throws {
        let read = try FinancialEngineRead(ledger: sourceBook, basis: review.basis)
        let projection = try InvestmentOpeningProjection.evaluate(review, read: read, at: instant)
        let proposed = projection.holding.position
        let position = try AssetPosition(
            id: proposed.id,
            metadata: rebasedMetadata(proposed.metadata, previous: review.source.position.metadata, at: instant),
            asset: proposed.asset, account: proposed.account, basis: proposed.basis)
        let lots = try projection.holding.records.lots.map { lot in
            try CostLot(
                id: lot.id,
                metadata: rebasedMetadata(
                    lot.metadata, previous: review.source.records.lots.first?.metadata, at: instant,
                    state: lot.metadata.state),
                position: lot.position, basis: lot.basis)
        }
        holdings.upsert(
            try .init(position: position, costCurrency: review.costCurrency, records: .init(lots: lots)),
            id: \.position.id)
    }
}
