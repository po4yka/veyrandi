import Foundation

public struct PortfolioAllocationTarget: Hashable, Sendable {
    public let asset: ScopedReference<Asset>
    public let weight: ExactDecimal
    public init(asset: ScopedReference<Asset>, weight: ExactDecimal) throws {
        try PlanningValidation.fraction(weight)
        self.asset = asset
        self.weight = weight
    }
}
public struct PortfolioAllocationLine: Hashable, Sendable {
    public let asset: ScopedReference<Asset>
    public let currentValue: ExactQuantity
    public let currentWeight: ExactRational
    public let targetWeight: ExactDecimal
    public let difference: ExactRational
    public let rebalanceValue: ExactQuantity
}
public struct PortfolioAllocation: Hashable, Sendable {
    public let valuations: [AssetValuation]
    public let targets: [PortfolioAllocationTarget]
    public let total: ExactQuantity
    public let lines: [PortfolioAllocationLine]
}
public enum PortfolioAllocationEngine {
    public static func evaluate(
        valuations: [AssetValuation], targets: [PortfolioAllocationTarget], unpriced: [ScopedReference<Asset>],
        context: FinancialCalculationContext, currentBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<PortfolioAllocation> {
        try context.requireCurrent(currentBasis)
        let captured = try capturing(valuations, context: context)
        try PlanningValidation.unique(targets.map(\.asset))
        let sum = try targets.reduce(ExactDecimal.zero) { try $0.adding($1.weight) }
        guard sum == .one else { throw DomainValidationError.invalidValue("portfolio target weights") }
        for target in targets { try target.asset.require(spaceID: context.basis.spaceID) }
        for asset in unpriced { try asset.require(spaceID: context.basis.spaceID) }
        var values: [ScopedReference<Asset>: ExactQuantity] = [:]
        var total = ExactQuantity(value: .zero, unit: .money(context.reportingCurrency))
        var gaps: [String] = []
        let valued = Set(valuations.map(\.holding.asset))
        let unvalued = Set(targets.map(\.asset)).subtracting(valued).union(unpriced)
        gaps.append(
            contentsOf: unvalued.map(\.id.rawValue.uuidString).sorted().map { "missing portfolio valuation \($0)" })
        for valuation in valuations {
            try valuation.holding.asset.require(spaceID: context.basis.spaceID)
            guard let value = valuation.reportingValue else {
                gaps.append("missing portfolio valuation \(valuation.holding.asset.id.rawValue.uuidString)")
                continue
            }
            try value.unit.requireMatching(total.unit)
            guard !value.value.isNegative else { throw DomainValidationError.outOfRange("negative portfolio value") }
            values[valuation.holding.asset] = try
                (values[valuation.holding.asset]
                ?? ExactQuantity(value: .zero, unit: total.unit)).adding(value)
            total = try total.adding(value)
        }
        guard gaps.isEmpty, total.value.isPositive else {
            return try FinancialCalculationResult(
                context: captured, formula: "portfolio-allocation", value: nil,
                gaps: gaps.isEmpty ? ["zero portfolio total"] : gaps)
        }
        let assets = Set(values.keys).union(targets.map(\.asset)).sorted {
            $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
        }
        let lines = try assets.map { asset in
            let value = values[asset] ?? ExactQuantity(value: .zero, unit: total.unit)
            let target = targets.first(where: { $0.asset == asset })?.weight ?? .zero
            let weight = try value.value.divided(by: total.value)
            return try PortfolioAllocationLine(
                asset: asset, currentValue: value, currentWeight: weight,
                targetWeight: target, difference: weight.subtracting(ExactRational(target)),
                rebalanceValue: total.scaled(by: ExactRational(target)).subtracting(value))
        }
        return try FinancialCalculationResult(
            context: captured, formula: "portfolio-allocation",
            value: PortfolioAllocation(valuations: valuations, targets: targets, total: total, lines: lines))
    }

    private static func capturing(
        _ valuations: [AssetValuation], context: FinancialCalculationContext
    ) throws -> FinancialCalculationContext {
        var captured = context
        for valuation in valuations {
            guard valuation.context.basis == context.basis, valuation.context.cutoff == context.cutoff,
                valuation.context.reportingCurrency == context.reportingCurrency,
                valuation.context.rates == context.rates,
                valuation.context.exchangePolicy == context.exchangePolicy
            else { throw DomainValidationError.conflict }
            captured = try captured.capturing(valuation.context.inputs)
        }
        try PlanningValidation.unique(valuations.map { $0.holding.position })
        guard valuations.allSatisfy({ $0.holding.asOf == context.cutoff }) else { throw DomainValidationError.conflict }
        return captured
    }
}
