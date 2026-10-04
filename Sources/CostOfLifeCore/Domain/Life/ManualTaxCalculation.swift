public struct ManualTaxInput: Hashable, Sendable {
    public let context: FinancialCalculationContext
    public let rule: ManualTaxRule
    public let date: FinancialDate
    public let base: ExactQuantity

    public init(context: FinancialCalculationContext, rule: ManualTaxRule, date: FinancialDate, base: ExactQuantity) {
        self.context = context
        self.rule = rule
        self.date = date
        self.base = base
    }
}

extension LifeCalculationEngine {
    public static func tax(
        _ input: ManualTaxInput, currentReadBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<ExactQuantity> {
        try input.context.requireCurrent(currentReadBasis)
        try input.rule.metadata.require(spaceID: input.context.basis.spaceID)
        guard input.rule.metadata.state.hasFinancialEffect, input.rule.effective.contains(input.date) else {
            throw DomainValidationError.missingReference("effective user tax rule")
        }
        guard !input.base.value.isNegative else { throw DomainValidationError.outOfRange("tax base") }
        try input.base.unit.requireMatching(.money(input.context.reportingCurrency))
        let value: ExactQuantity?
        switch input.rule.method {
        case .rate(let rate): value = try input.base.scaled(by: ExactRational(rate))
        case .fixed(let amount): value = try input.context.converted(amount)
        }
        let record = FinancialInputCapture.record(
            ScopedReference(spaceID: input.rule.metadata.spaceID, id: input.rule.id), metadata: input.rule.metadata)
        let captured = try input.context.capturing([record])
        return try FinancialCalculationResult(
            context: captured, formula: "user-tax", value: value, gaps: value == nil ? ["tax conversion"] : [])
    }
}
