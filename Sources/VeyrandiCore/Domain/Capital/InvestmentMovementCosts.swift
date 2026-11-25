enum InvestmentMovementCosts {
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
    public static let investmentTradeBlocked = invalidState("investment trade blocked by later history")
}
