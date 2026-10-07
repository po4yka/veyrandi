import Testing
import VeyrandiCore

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
        #expect(result.read == input)
        #expect(result.calculation.value?.value == (try ExactRational(ExactDecimal("20"))))
        let retained = try #require(
            result.calculation.context.inputs.first {
                $0.reference.matches(
                    reference: .init(
                        spaceID: base.metadata.spaceID, id: rule.id))
            })
        #expect(retained.values.contains(.label(name: "method", value: "rate")))
        #expect(retained.values.contains(.quantity(name: "rate", value: try ExactDecimal("0.25"))))
        #expect(retained.values.contains(.date(name: "effectiveStart", value: base.day)))
        #expect(retained.values.contains(.date(name: "effectiveEnd", value: base.day)))
    }
    @Test func fixedTaxKeepsRequestAndMissingConversion() throws {
        let base = try FinancialEngineFixture()
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let date = try base.day.adding(days: 1)
        let rule = try ManualTaxRule(
            metadata: base.metadata, name: "Fixed scenario",
            effective: .init(start: base.day, end: date), method: .fixed(Money("10", currency: .eur)))
        let input = ManualTaxInput(
            context: context, rule: rule, date: date,
            base: MoneyCalculations.quantity(try Money("80", currency: .usd)))
        let result = try LifeCalculationEngine.tax(input, currentReadBasis: base.basis)
        #expect(result.read == input)
        #expect(result.calculation.value == nil)
        #expect(!result.calculation.gaps.isEmpty)
        let fields = try #require(result.calculation.context.inputs.first).values
        #expect(fields.contains(.money(name: "fixedAmount", value: try Money("10", currency: .eur))))
        if case .missing = try result.calculation.inputValue(name: "tax", currentReadBasis: base.basis) {
        } else {
            Issue.record("Missing fixed tax FX must remain unavailable")
        }
    }

    @Test func sameRuleCanUseIndependentScenarioBases() throws {
        let base = try FinancialEngineFixture()
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let rule = try ManualTaxRule(
            metadata: base.metadata, name: "Rate scenario",
            effective: .init(start: base.day, end: base.day), method: .rate(ExactDecimal("0.25")))
        let first = try LifeCalculationEngine.tax(
            .init(
                context: context, rule: rule, date: base.day,
                base: MoneyCalculations.quantity(Money("80", currency: .usd))), currentReadBasis: base.basis)
        let second = try LifeCalculationEngine.tax(
            .init(
                context: first.calculation.context, rule: rule, date: base.day,
                base: MoneyCalculations.quantity(Money("100", currency: .usd))), currentReadBasis: base.basis)
        #expect(first.calculation.value?.value == (try ExactRational(ExactDecimal("20"))))
        #expect(second.calculation.value?.value == (try ExactRational(ExactDecimal("25"))))
        #expect(first.read.base != second.read.base)
    }

}
