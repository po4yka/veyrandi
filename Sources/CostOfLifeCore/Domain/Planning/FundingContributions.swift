public struct FundingContributionInput: Hashable, Sendable {
    public let asOf: FinancialDate
    public let slots: [FinancialDate]
    public let recurringAmounts: [FinancialDate: Money]

    public init(asOf: FinancialDate, slots: [FinancialDate], recurringAmounts: [FinancialDate: Money] = [:]) throws {
        try PlanningValidation.unique(slots)
        guard slots.count <= 4096 else { throw DomainValidationError.outOfRange("contribution slots") }
        self.asOf = asOf
        self.slots = slots.sorted()
        self.recurringAmounts = recurringAmounts
    }
}

public struct FundingContribution: Hashable, Sendable {
    public let date: FinancialDate
    public let money: Money
}

public struct FundingContributionPlan: Hashable, Sendable {
    public let target: ScopedReference<FundingTarget>
    public let suggestions: [FundingContribution]
    public let remainingNeed: Money?
    public let unavailable: String?
}

extension FundingEngine {
    public static func contributions(
        target: FundingTarget, funded: Money, input: FundingContributionInput
    ) throws -> FundingContributionPlan {
        try PlanningValidation.nonnegative(funded)
        let calculation = try FundingContributionCalculation(target: target, funded: funded, input: input)
        let result = try calculation.resolve()
        return FundingContributionPlan(
            target: ScopedReference(spaceID: target.metadata.spaceID, id: target.id),
            suggestions: result.suggestions, remainingNeed: calculation.need, unavailable: result.unavailable)
    }
}
