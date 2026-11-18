public import Foundation

public struct InvestmentEvaluation: Hashable, Sendable {
    public let holding: FinancialCalculationResult<AssetHolding>
    public let cost: FinancialCalculationResult<CostBasisHistory>
    public let valuation: FinancialCalculationResult<AssetValuation>?
}

public enum InvestmentEngine {
    public static func evaluate(
        _ plan: InvestmentHoldingPlan, read: FinancialEngineRead, cutoff: FinancialDate, at instant: Date
    ) throws -> InvestmentEvaluation {
        guard read.ledger.capital.holdings.contains(plan),
            let asset = read.ledger.capital.assets.first(where: { $0.asset.id == plan.position.asset.id })
        else { throw DomainValidationError.conflict }
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: plan.costCurrency)
        let assets = read.ledger.capital.assets
        let holding = try AssetPositionRun.evaluate(
            plan.holdingInput(asset: asset, assets: assets, events: read.ledger.events, units: read.ledger.units),
            context: context, currentBasis: read.basis)
        let cost = try CostBasisEngine.evaluate(
            plan.costInput(asset: asset, assets: assets, events: read.ledger.events, units: read.ledger.units),
            context: context, currentBasis: read.basis)
        guard let position = holding.value, let history = cost.value else {
            return .init(holding: holding, cost: cost, valuation: nil)
        }
        try CapitalReconciliation.requireMatching(holding: position, history: history)
        // After a conversion the holding is of the target asset, so the quotes of that asset price it.
        let priced = position.pricedAsset(source: asset, assets: assets)
        let valuationContext = try context.capturing(CapitalArithmetic.inputs(priced.quotes))
        let policy = try ValuationQuotePolicy(
            asOfInstant: instant, maximumAgeBySource: priced.maximumAgeBySource, explicitQuote: priced.selectedQuote)
        // A retained observation does not grant implicit selection. Zero owned quantity still values to zero.
        let quotes = priced.selectedQuote == nil ? [] : priced.quotes
        let valuation = try ValuationEngine.evaluate(
            holding: position, quotes: quotes, policy: policy, context: valuationContext, currentBasis: read.basis)
        return .init(holding: holding, cost: cost, valuation: valuation)
    }
}
