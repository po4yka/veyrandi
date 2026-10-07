import VeyrandiCore

struct RemainingPlanFixture {
    let finance: FinancialEngineFixture
    let plan: PlannedSpending
    let variant: PlanVariant
    let context: FinancialCalculationContext
    init() throws {
        finance = try FinancialEngineFixture()
        plan = try PlannedSpending(metadata: finance.metadata, definition: .init(name: "Move", kind: .relocation))
        variant = try PlanVariant(
            metadata: finance.metadata,
            plan: .init(spaceID: finance.metadata.spaceID, id: plan.id), name: "Selected")
        context = try FinancialCalculationContext(basis: finance.basis, cutoff: finance.day, reportingCurrency: .usd)
    }
    func cost(_ name: String, price: String?, kind: CostKind = .item, quantity: String = "1") throws -> CostComponent {
        try CostComponent(
            metadata: finance.metadata,
            variant: .init(spaceID: finance.metadata.spaceID, id: variant.id),
            definition: .init(
                name: name, kind: kind,
                pricing: .init(
                    quantity: price == nil ? nil : ExactDecimal(quantity),
                    unitPrice: price.map { try Money($0, currency: .usd) }, estimate: EstimateRange())))
    }
    func estimate(
        _ costs: [CostComponent], horizon: FinancialDateRange? = nil
    ) throws -> FinancialCalculationResult<PlanCostCalculation> {
        var input = PlanCostInput(plan: plan, variants: [variant], selected: [variant.id], components: costs)
        input.horizon = horizon
        return try PlanCostEngine.evaluate(input, context: context, current: finance.basis)
    }
}
