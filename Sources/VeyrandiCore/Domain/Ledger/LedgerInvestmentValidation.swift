extension LedgerBook {
    func validateInvestments() throws {
        guard capital.assets.count <= 4096, capital.holdings.count <= 4096 else {
            throw DomainValidationError.outOfRange("investment catalog")
        }
        try PlanningValidation.unique(capital.assets.map { $0.asset.id })
        try PlanningValidation.unique(capital.holdings.map { $0.position.id })
        try PlanningValidation.unique(capital.assets.flatMap { $0.quotes.map(\.id) })
        try PlanningValidation.unique(capital.assets.flatMap { $0.actions.map(\.id) })
        try PlanningValidation.unique(capital.holdings.flatMap { $0.records.trades.map(\.id) })
        try PlanningValidation.unique(capital.holdings.flatMap { $0.records.lots.map(\.id) })
        try PlanningValidation.unique(capital.holdings.flatMap { $0.records.movements.map(\.id) })
        try PlanningValidation.unique(capital.holdings.flatMap { $0.records.disposals.map(\.id) })
        try requireUniqueInvestmentActuals()
        for asset in capital.assets { try asset.asset.metadata.require(spaceID: spaceID) }
        for plan in capital.holdings {
            try plan.position.metadata.require(spaceID: spaceID)
            guard let asset = capital.assets.first(where: { $0.asset.id == plan.position.asset.id }) else {
                throw DomainValidationError.missingReference("investment holding asset")
            }
            if let account = plan.position.account, !accounts.contains(where: { $0.id == account.id }) {
                throw DomainValidationError.missingReference("investment holding account")
            }
            try validateInvestment(plan, asset: asset)
        }
    }
    private func validateInvestment(_ plan: InvestmentHoldingPlan, asset: InvestmentAsset) throws {
        let dates =
            plan.records.movements.map { $0.definition.date } + plan.records.trades.map { $0.terms.date }
            + plan.chainActions(asset: asset, assets: capital.assets).map(\.date)
        let cutoff = dates.max().map { max($0, plan.position.basis.asOf) } ?? plan.position.basis.asOf
        let input = plan.holdingInput(asset: asset, assets: capital.assets, events: events, units: units)
        try AssetPositionRun.validateInput(input, space: spaceID, cutoff: cutoff)
        try requireDistributionCash(asset)
        let history = plan.costInput(asset: asset, assets: capital.assets, events: events, units: units)
        try CostBasisHistoryValidation.validate(history, space: spaceID, cutoff: cutoff)
        guard plan.position.metadata.state.hasFinancialEffect else { return }
        var holding = AssetHoldingState(input: input)
        try holding.reduce(to: cutoff)
        var cost = try CostBasisHistoryState(records: history, cutoff: cutoff, defaultCurrency: plan.costCurrency)
        try cost.run()
        try CapitalReconciliation.requireMatching(quantity: holding.quantity, inventory: cost.inventory)
        try CapitalReconciliation.requireMatching(basis: holding.basis, inventory: cost.inventory)
    }

    /// The cash of an effective distribution stays while the distribution does, so Trash cannot remove it alone.
    private func requireDistributionCash(_ asset: InvestmentAsset) throws {
        for action in asset.actions where action.metadata.state.hasFinancialEffect {
            guard case .positionDistribution(_, _, let reference) = action.kind else { continue }
            guard events.first(where: { $0.id == reference.id })?.metadata.state.hasFinancialEffect == true else {
                throw DomainValidationError.invalidState("distribution cash requires reviewed command")
            }
        }
    }
}
