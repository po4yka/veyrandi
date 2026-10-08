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

public struct ManualTaxCalculation: Hashable, Sendable {
    public let read: ManualTaxInput
    public let calculation: FinancialCalculationResult<ExactQuantity>
}

extension LifeCalculationEngine {
    public static func tax(
        _ input: ManualTaxInput, currentReadBasis: CalculationReadBasis
    ) throws -> ManualTaxCalculation {
        try input.context.requireCurrent(currentReadBasis)
        try input.rule.metadata.require(spaceID: input.context.basis.spaceID)
        guard input.rule.metadata.state.hasFinancialEffect, input.rule.effective.contains(input.date) else {
            throw DomainValidationError.missingReference("effective user tax rule")
        }
        guard !input.base.value.isNegative else { throw DomainValidationError.outOfRange("tax base") }
        try input.base.unit.requireMatching(.money(input.context.reportingCurrency))
        let value: ExactQuantity?
        var fields: [CalculationInputValue] = [
            .date(name: "effectiveStart", value: input.rule.effective.start),
            .date(name: "effectiveEnd", value: input.rule.effective.end),
        ]
        switch input.rule.method {
        case .rate(let rate):
            value = try input.base.scaled(by: ExactRational(rate))
            fields += [.label(name: "method", value: "rate"), .quantity(name: "rate", value: rate)]
        case .fixed(let amount):
            value = try input.context.converted(amount)
            fields += [.label(name: "method", value: "fixed"), .money(name: "fixedAmount", value: amount)]
        }
        let record = try FinancialInputCapture.record(
            ScopedReference(spaceID: input.rule.metadata.spaceID, id: input.rule.id), metadata: input.rule.metadata,
            values: fields)
        let captured = try input.context.capturing([record])
        return try .init(
            read: input,
            calculation: FinancialCalculationResult(
                context: captured, formula: "user-tax", value: value, gaps: value == nil ? ["tax conversion"] : []))
    }
}
