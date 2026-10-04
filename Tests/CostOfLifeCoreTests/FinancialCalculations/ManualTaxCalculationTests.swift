import CostOfLifeCore
import Testing

@Suite struct ManualTaxCalculationTests {
    @Test func userRateAppliesToTheExplicitTaxBase() throws {
        let base = try FinancialEngineFixture()
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let rule = try ManualTaxRule(
            metadata: base.metadata, name: "User scenario",
            effective: FinancialDateRange(start: base.day, end: base.day),
            method: .rate(ExactDecimal("0.25")))
        let input = ManualTaxInput(
            context: context, rule: rule, date: base.day,
            base: MoneyCalculations.quantity(try Money("80", currency: .usd))
        )
        let result = try LifeCalculationEngine.tax(input, currentReadBasis: base.basis)
        #expect(result.value?.value == (try ExactRational(ExactDecimal("20"))))
    }
}
