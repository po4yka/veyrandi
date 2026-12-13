public import Foundation

public struct InvestmentOpeningProjection: Hashable, Sendable {
    public let before: InvestmentEvaluation
    public let after: InvestmentEvaluation
    public let holding: InvestmentHoldingPlan
    public let balances: [LedgerUnitBalance]
    public static func evaluate(
        _ review: ReviewedInvestmentOpening, read: FinancialEngineRead, at instant: Date
    ) throws -> Self {
        try review.requireCurrentDay(at: instant)
        try InvestmentOpeningValidation.requireCurrent(review, read: read.investments)
        let before = try InvestmentEngine.evaluate(
            review.source, read: read.investments, cutoff: review.cutoff, at: instant)
        let holding = try replacement(review, at: instant)
        let book = read.ledger
        let capital = LedgerCapitalCatalog(
            debts: book.capital.debts, assets: book.capital.assets,
            holdings: book.capital.holdings.map { $0.position.id == holding.position.id ? holding : $0 },
            noncash: book.capital.noncash,
            snapshots: book.capital.snapshots)
        let candidate = try LedgerBook(
            spaceID: book.spaceID, generation: book.generation, accounts: book.accounts, units: book.units,
            openings: book.openings, events: book.events, reconciliations: book.reconciliations, catalog: book.catalog,
            planning: book.planning, capital: capital, execution: book.execution)
        let after = try InvestmentEngine.evaluate(
            holding, read: FinancialEngineRead(ledger: candidate, basis: read.basis).investments, cutoff: review.cutoff,
            at: instant)
        return .init(before: before, after: after, holding: holding, balances: try book.balances(asOf: review.cutoff))
    }
    private static func replacement(
        _ review: ReviewedInvestmentOpening, at instant: Date
    ) throws -> InvestmentHoldingPlan {
        let source = review.source.position
        let position = try AssetPosition(
            id: source.id, metadata: source.metadata, asset: source.asset, account: review.account,
            basis: review.opening, includedInNetWorth: source.includedInNetWorth, image: source.image)
        let retained = review.source.records
        let lots: [CostLot]
        if review.opening.quantity.isPositive {
            let metadata =
                try retained.openingLot?.metadata
                ?? RecordMetadata(spaceID: review.basis.spaceID, createdAt: instant)
            let active = try RecordMetadata(
                spaceID: metadata.spaceID, revision: metadata.revision, createdAt: metadata.createdAt,
                updatedAt: instant, state: .active)
            let lot = try CostLot(
                id: review.openingLotID, metadata: active,
                position: .init(spaceID: review.basis.spaceID, id: source.id),
                basis: .init(
                    acquired: review.opening.asOf, quantity: review.opening.quantity, cost: review.opening.cost))
            lots = [lot]
        } else if let old = retained.openingLot {
            let removed = try RecordMetadata(
                spaceID: old.metadata.spaceID, revision: old.metadata.revision, createdAt: old.metadata.createdAt,
                updatedAt: instant, state: .trashed(removedAt: instant))
            lots = [try .init(id: old.id, metadata: removed, position: old.position, basis: old.basis)]
        } else {
            lots = []
        }
        let tradeLots = retained.lots.filter { retained.acquisitionTrades[$0.id] != nil }
        let removedLots = retained.lots.filter {
            retained.acquisitionTrades[$0.id] == nil && $0.id != retained.openingLot?.id
                && !$0.metadata.state.hasFinancialEffect
        }
        return try .init(
            position: position, costCurrency: review.costCurrency,
            records: .init(
                movements: retained.movements, lots: lots + removedLots + tradeLots, trades: retained.trades,
                disposals: retained.disposals, acquisitionTrades: retained.acquisitionTrades,
                cashSelections: retained.cashSelections, movementCosts: retained.movementCosts))
    }
}
