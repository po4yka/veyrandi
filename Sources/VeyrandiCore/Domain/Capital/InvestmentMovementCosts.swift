/// The cost that each accepted sale removes from its holding.
///
/// A sale stores this cost with its asset movement. Under the average policy the cost depends on every record
/// before the sale, so a trade that is inserted before an accepted sale, or a reversal of an earlier trade, changes
/// it. One replay of the cost history gives the cost of every effective sale again, so the holding basis and the
/// cost history stay equal.
enum InvestmentMovementCosts {
    /// `assets` holds the assets that a conversion of `asset` can lead to, so a sale after a conversion is
    /// replayed with the actions of the asset that the holding then holds.
    static func rebuilt(
        _ plan: InvestmentHoldingPlan, asset: InvestmentAsset, assets: [InvestmentAsset]
    ) throws -> InvestmentHoldingPlan {
        let records = plan.records
        let sales = records.trades.filter { $0.metadata.state.hasFinancialEffect && $0.terms.side == .sell }
        guard !sales.isEmpty else { return plan }
        let dates =
            records.trades.map { $0.terms.date } + records.movements.map { $0.definition.date }
            + records.lots.map { $0.basis.acquired }
            + plan.chainActions(asset: asset, assets: assets).map(\.date)
        let cutoff = dates.max().map { max($0, plan.position.basis.asOf) } ?? plan.position.basis.asOf
        var history = try CostBasisHistoryState(
            records: plan.costInput(asset: asset, assets: assets, events: [], units: []), cutoff: cutoff,
            defaultCurrency: plan.costCurrency)
        try history.run()
        var costs = records.movementCosts
        for sale in sales {
            let movements = records.movements.filter {
                $0.metadata.state.hasFinancialEffect && $0.definition.cashEvent?.id == sale.cashEvent.id
            }
            guard movements.count == 1, let movement = movements.first else {
                throw DomainValidationError.missingReference("investment trade movement")
            }
            let reference = ScopedReference<Trade>(spaceID: sale.metadata.spaceID, id: sale.id)
            // A sale from a lot of unknown cost has no cost, as at its acceptance.
            costs[movement.id] = history.realized[reference]?.disposedBasis
        }
        return try .init(
            position: plan.position, costCurrency: plan.costCurrency,
            records: .init(
                movements: records.movements, lots: records.lots, trades: records.trades,
                disposals: records.disposals, acquisitionTrades: records.acquisitionTrades,
                cashSelections: records.cashSelections, corporateLots: records.corporateLots, movementCosts: costs,
                basisTreatments: records.basisTreatments, adjustmentCosts: records.adjustmentCosts))
    }

    /// The lot rows of an accepted sale are fixed. A trade or reversal that would give a later sale other lots
    /// cannot be accepted, so it fails with `blocked` instead of the replay error.
    static func rebuilt(
        _ plan: InvestmentHoldingPlan, asset: InvestmentAsset, assets: [InvestmentAsset],
        blocked: DomainValidationError
    ) throws -> InvestmentHoldingPlan {
        do {
            return try rebuilt(plan, asset: asset, assets: assets)
        } catch let error as DomainValidationError {
            guard error == .invalidValue("actual lot allocation disagrees with selected policy") else { throw error }
            throw blocked
        }
    }
}

extension DomainValidationError {
    /// A later accepted sale would take other lots with the trade in the history.
    public static let investmentTradeBlocked = invalidState("investment trade blocked by later history")
}
