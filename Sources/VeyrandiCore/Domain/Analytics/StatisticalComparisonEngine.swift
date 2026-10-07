public struct StatisticalComparison: Hashable, Sendable {
    public let selected: StatisticalSelectedValue
    public let reference: StatisticalMetricContract
    public let distribution: StatisticalDistribution
    public let transform: StatisticalApprovedTransform?
    public let position: DistributionPosition
}

public enum StatisticalComparisonEngine {
    public static func compare(
        context: FinancialCalculationContext, current: CalculationReadBasis,
        selected: StatisticalSelectedValue,
        reference: (contract: StatisticalMetricContract, distribution: StatisticalDistribution),
        transform: StatisticalApprovedTransform? = nil
    ) throws -> FinancialCalculationResult<StatisticalComparison> {
        try context.requireCurrent(current)
        var aligned = selected.value.value
        if selected.contract != reference.contract {
            guard let transform, transform.source == selected.contract, transform.target == reference.contract else {
                let field = selected.contract.firstDifference(from: reference.contract) ?? "contract"
                return try .init(
                    context: context, formula: "statistics.compare", value: nil,
                    gaps: ["incompatible metric contract: " + field])
            }
            aligned = try aligned.multiplied(by: transform.factor)
        } else if let transform {
            guard transform.source == selected.contract, transform.target == reference.contract,
                transform.factor == .one
            else { throw DomainValidationError.invalidValue("unneeded statistical transform") }
        }
        guard let position = try reference.distribution.position(of: aligned) else {
            return try .init(
                context: context, formula: "statistics.compare", value: nil, gaps: ["unsupported distribution tail"])
        }
        return try .init(
            context: context, formula: "statistics.compare",
            value: StatisticalComparison(
                selected: selected, reference: reference.contract, distribution: reference.distribution,
                transform: transform, position: position))
    }
}
