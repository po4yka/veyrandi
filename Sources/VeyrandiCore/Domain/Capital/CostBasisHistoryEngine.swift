extension CostBasisEngine {
    public static func evaluate(
        _ records: CostBasisRecords, context: FinancialCalculationContext,
        currentBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<CostBasisHistory> {
        try context.requireCurrent(currentBasis)
        try CostBasisHistoryValidation.validate(records, space: context.basis.spaceID, cutoff: context.cutoff)
        let captured = try context.capturing(
            CapitalArithmetic.inputs([records.position])
                + CapitalArithmetic.inputs(records.lots) + CapitalArithmetic.inputs(records.trades)
                + CapitalArithmetic.inputs(records.disposals) + CapitalArithmetic.inputs(records.events)
                + CapitalArithmetic.inputs(records.accountUnits)
                + CapitalArithmetic.inputs(records.actions))
        guard records.position.metadata.state.hasFinancialEffect else {
            return try FinancialCalculationResult(
                context: captured, formula: "cost-basis-history", value: nil,
                gaps: ["inactive cost position"])
        }
        var state = try CostBasisHistoryState(
            records: records, cutoff: context.cutoff, defaultCurrency: context.reportingCurrency)
        try state.run()
        return try FinancialCalculationResult(
            context: captured, formula: "cost-basis-history", value: state.value,
            gaps: state.gaps)
    }
}
