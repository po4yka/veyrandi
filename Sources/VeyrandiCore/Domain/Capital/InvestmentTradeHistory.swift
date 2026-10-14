enum InvestmentTradeHistory {
    static func append(
        _ review: ReviewedInvestmentTrade, disposal: CostBasisDisposal?
    ) throws -> InvestmentHoldingPlan {
        let old = review.source.records
        let reference = ScopedReference<Trade>(spaceID: review.basis.spaceID, id: review.trade.id)
        var lots = old.lots; var acquisitions = old.acquisitionTrades; var costs = old.movementCosts
        if review.trade.terms.side == .buy {
            let cost = try review.trade.terms.gross.adding(review.trade.terms.fees)
            lots.append(
                try CostLot(
                    id: review.acquisitionLotID, metadata: review.trade.metadata, position: review.trade.position,
                    basis: .init(acquired: review.trade.terms.date, quantity: review.trade.terms.quantity, cost: cost)))
            acquisitions[review.acquisitionLotID] = reference
            costs[review.movement.id] = try CostBasisEngine.acquisitionCost(review.trade)
        } else if let cost = disposal?.disposedBasis {
            costs[review.movement.id] = cost
        }
        let disposals = try (disposal?.allocations ?? []).map { allocation in
            guard let id = review.disposalIDs[allocation.lot.id] else {
                throw DomainValidationError.missingReference("reviewed investment disposal identity")
            }
            return try LotDisposal(
                id: id, metadata: review.trade.metadata, lot: allocation.lot, trade: reference,
                quantity: allocation.quantity)
        }
        let selection = try TradeCashSelection(
            trade: reference,
            components: review.event.components.map { .init(spaceID: review.basis.spaceID, id: $0.id) })
        let records = InvestmentHoldingRecords(
            movements: old.movements + [review.movement], lots: lots, trades: old.trades + [review.trade],
            disposals: old.disposals + disposals, acquisitionTrades: acquisitions,
            cashSelections: old.cashSelections + [selection], corporateLots: old.corporateLots, movementCosts: costs,
            basisTreatments: old.basisTreatments, adjustmentCosts: old.adjustmentCosts)
        return try .init(position: review.source.position, costCurrency: review.source.costCurrency, records: records)
    }
}
