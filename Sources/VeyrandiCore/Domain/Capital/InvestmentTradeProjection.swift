public struct InvestmentTradeProjection: Hashable, Sendable {
    public let before: InvestmentEvaluation
    public let after: InvestmentEvaluation
    public let holding: InvestmentHoldingPlan
    public let beforeBalances: [LedgerUnitBalance]
    public let balances: [LedgerUnitBalance]
    public let disposal: CostBasisDisposal?
    public static func evaluate(_ review: ReviewedInvestmentTrade, read: FinancialEngineRead) throws -> Self {
        try InvestmentTradeValidation.requireCurrent(review, read: read)
        let before = try InvestmentEngine.evaluate(
            review.source, read: read, cutoff: review.trade.terms.date, at: review.event.dates.recordedAt)
        guard let history = before.cost.value else {
            throw DomainValidationError.invalidState("investment inventory unavailable")
        }
        let disposal =
            try review.trade.terms.side == .sell
            ? CostBasisEngine.dispose(
                review.trade, inventory: history.inventory, policy: review.source.position.basis.costPolicy,
                selected: review.selectedLots) : nil
        let book = read.ledger
        guard let asset = book.capital.assets.first(where: { $0.asset.id == review.source.position.asset.id }) else {
            throw DomainValidationError.conflict
        }
        // The new trade can lie before an accepted sale, so the cost of every sale comes from one replay.
        let holding = try InvestmentMovementCosts.rebuilt(
            InvestmentTradeHistory.append(review, disposal: disposal), asset: asset, assets: book.capital.assets,
            blocked: .investmentTradeBlocked)
        let capital = LedgerCapitalCatalog(
            debts: book.capital.debts, assets: book.capital.assets,
            holdings: book.capital.holdings.map { $0.position.id == holding.position.id ? holding : $0 },
            noncash: book.capital.noncash,
            snapshots: book.capital.snapshots)
        let candidate = try LedgerBook(
            spaceID: book.spaceID, generation: book.generation, accounts: book.accounts, units: book.units,
            openings: book.openings, events: book.events + [review.event], catalog: book.catalog,
            planning: book.planning, capital: capital, execution: book.execution)
        let afterRead = try FinancialEngineRead(ledger: candidate, basis: read.basis)
        let after = try InvestmentEngine.evaluate(
            holding, read: afterRead, cutoff: review.cutoff, at: review.event.dates.recordedAt)
        return .init(
            before: before, after: after, holding: holding, beforeBalances: try book.balances(asOf: review.cutoff),
            balances: try candidate.balances(asOf: review.cutoff),
            disposal: disposal)
    }
}
