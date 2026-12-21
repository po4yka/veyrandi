public import Foundation

public struct InvestmentEvaluation: Hashable, Sendable {
    public let holding: FinancialCalculationResult<AssetHolding>
    public let cost: FinancialCalculationResult<CostBasisHistory>
    public let valuation: FinancialCalculationResult<AssetValuation>?

    public func gain() throws -> ExactQuantity? {
        guard let value = valuation?.value?.originalValue, let position = holding.value,
            position.quantity.isPositive, let cost = position.currentBasis, cost.unit == value.unit
        else { return nil }
        return try value.subtracting(cost.scaled(by: .init(position.ownership)))
    }
}

public enum InvestmentEngine {
    public static func evaluate(
        _ plan: InvestmentHoldingPlan, read: InvestmentRead, cutoff: FinancialDate, at instant: Date
    ) throws -> InvestmentEvaluation {
        guard read.holdings.contains(plan),
            let asset = read.assets.first(where: { $0.asset.id == plan.position.asset.id })
        else { throw DomainValidationError.conflict }
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: plan.costCurrency)
        let assets = read.assets
        let events = read.events
        let holding = try AssetPositionRun.evaluate(
            plan.holdingInput(asset: asset, assets: assets, events: events, units: read.units),
            context: context, currentBasis: read.basis)
        let cost = try CostBasisEngine.evaluate(
            plan.costInput(asset: asset, assets: assets, events: events, units: read.units),
            context: context, currentBasis: read.basis)
        guard let position = holding.value, let history = cost.value else {
            return .init(holding: holding, cost: cost, valuation: nil)
        }
        try CapitalReconciliation.requireMatching(holding: position, history: history)
        let priced = position.pricedAsset(source: asset, assets: assets)
        let valuationContext = try context.capturing(CapitalArithmetic.inputs(priced.quotes))
        let policy = try ValuationQuotePolicy(
            asOfInstant: instant, maximumAgeBySource: priced.maximumAgeBySource, explicitQuote: priced.selectedQuote)
        let quotes = priced.selectedQuote == nil ? [] : priced.quotes
        let valuation = try ValuationEngine.evaluate(
            holding: position, quotes: quotes, policy: policy, context: valuationContext, currentBasis: read.basis)
        return .init(holding: holding, cost: cost, valuation: valuation)
    }
}
