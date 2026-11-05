public import Foundation

public struct ValuationQuotePolicy: Hashable, Sendable {
    public let asOfInstant: Date
    public let maximumAgeBySource: [String: TimeInterval]
    public let manualFirst: Bool
    public let explicitQuote: ScopedReference<PriceObservation>?
    public init(
        asOfInstant: Date, maximumAgeBySource: [String: TimeInterval] = [:], manualFirst: Bool = true,
        explicitQuote: ScopedReference<PriceObservation>? = nil
    ) throws {
        guard asOfInstant.timeIntervalSinceReferenceDate.isFinite,
            maximumAgeBySource.values.allSatisfy({ $0.isFinite && $0 >= 0 })
        else {
            throw DomainValidationError.outOfRange("quote freshness")
        }
        self.asOfInstant = asOfInstant
        self.maximumAgeBySource = maximumAgeBySource
        self.manualFirst = manualFirst
        self.explicitQuote = explicitQuote
    }
}
public struct AssetValuation: Hashable, Sendable {
    public let context: FinancialCalculationContext
    public let holding: AssetHolding
    public let quote: PriceObservation?
    public let originalValue: ExactQuantity
    public let reportingValue: ExactQuantity?
}

public enum ValuationEngine {
    public static func evaluate(
        holding: AssetHolding, quotes: [PriceObservation], policy: ValuationQuotePolicy,
        context: FinancialCalculationContext, currentBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<AssetValuation> {
        try context.requireCurrent(currentBasis)
        guard holding.asOf == context.cutoff, holding.context.basis == context.basis else {
            throw DomainValidationError.conflict
        }
        let captured = try context.capturing(
            try holding.input.capturedRecords() + CapitalArithmetic.inputs(quotes))
        try holding.asset.require(spaceID: context.basis.spaceID)
        try CapitalArithmetic.scoped(quotes, space: context.basis.spaceID)
        try policy.explicitQuote?.require(spaceID: context.basis.spaceID)
        let owned = try ExactRational(holding.quantity).multiplied(by: ExactRational(holding.ownership))
        if owned.isZero {
            let zero = ExactQuantity(value: .zero, unit: .money(context.reportingCurrency))
            return try FinancialCalculationResult(
                context: captured, formula: "owned-asset-valuation",
                value: AssetValuation(
                    context: captured, holding: holding, quote: nil, originalValue: zero, reportingValue: zero))
        }
        // A price from before a split is the price of an old unit, so it cannot value the new quantity.
        let lastSplit = holding.input.actions.filter { action in
            guard case .split = action.kind else { return false }
            return action.metadata.state.hasFinancialEffect && action.date <= context.cutoff
        }.map(\.date).max()
        let candidates = quotes.filter { quote in
            quote.asset == holding.asset && quote.metadata.state.hasFinancialEffect
                && quote.basis.financialDate <= context.cutoff
                && quote.basis.observedAt <= policy.asOfInstant
                && lastSplit.map { quote.basis.financialDate >= $0 } ?? true
        }
        let quote = try selected(candidates, policy: policy)
        guard let quote else {
            return try FinancialCalculationResult(
                context: captured, formula: "owned-asset-valuation", value: nil,
                gaps: ["missing or stale price"])
        }
        let amount = try owned.multiplied(by: ExactRational(quote.basis.unitPrice.amount))
        let original = ExactQuantity(value: amount, unit: .money(quote.basis.unitPrice.currency))
        let reporting = try converted(original, context: context)
        return try FinancialCalculationResult(
            context: captured, formula: "owned-asset-valuation",
            value: AssetValuation(
                context: captured, holding: holding, quote: quote, originalValue: original, reportingValue: reporting),
            gaps: reporting == nil ? ["missing valuation FX"] : [])
    }

    private static func selected(
        _ candidates: [PriceObservation], policy: ValuationQuotePolicy
    ) throws -> PriceObservation? {
        if let reference = policy.explicitQuote {
            guard let quote = candidates.first(where: { $0.id == reference.id }) else { return nil }
            return fresh(quote, policy: policy) ? quote : nil
        }
        let fresh = candidates.filter { fresh($0, policy: policy) }
        let manual = fresh.filter { $0.basis.origin == .manual }
        let chosen = policy.manualFirst && !manual.isEmpty ? manual : fresh
        let sorted = chosen.sorted {
            if $0.basis.financialDate != $1.basis.financialDate {
                return $0.basis.financialDate > $1.basis.financialDate
            }
            if $0.basis.observedAt != $1.basis.observedAt { return $0.basis.observedAt > $1.basis.observedAt }
            return $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
        }
        guard let first = sorted.first else { return nil }
        if sorted.contains(where: {
            $0.basis.financialDate == first.basis.financialDate && $0.basis.observedAt == first.basis.observedAt
                && $0.basis.unitPrice != first.basis.unitPrice
        }) {
            throw DomainValidationError.invalidValue("conflicting price observations")
        }
        return first
    }

    private static func fresh(_ quote: PriceObservation, policy: ValuationQuotePolicy) -> Bool {
        if let expires = quote.basis.expiresAt, expires < policy.asOfInstant { return false }
        switch quote.basis.origin {
        case .manual: return true
        case .provider(let identifier, _):
            guard let maximum = policy.maximumAgeBySource[identifier] else { return false }
            return policy.asOfInstant.timeIntervalSince(quote.basis.observedAt) <= maximum
        }
    }

    private static func converted(
        _ quantity: ExactQuantity, context: FinancialCalculationContext
    ) throws -> ExactQuantity? {
        guard case .money(let currency) = quantity.unit else { throw DomainValidationError.currencyMismatch }
        if currency == context.reportingCurrency { return quantity }
        guard let multiplier = try context.converted(Money(.one, currency: currency)) else { return nil }
        return try multiplier.scaled(by: quantity.value)
    }
}
