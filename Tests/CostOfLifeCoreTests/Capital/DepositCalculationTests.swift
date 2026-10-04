import CostOfLifeCore
import Testing

struct DepositCalculationTests {
    @Test func depositFlowOutsideAgreementIsRejected() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let agreement = try DepositAgreement(
            metadata: metadata,
            accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money("1000", currency: .usd))
        let flow = try DepositCashFlow(date: CapitalCalculationFixture.date(3), money: Money("10", currency: .usd))
        #expect(throws: DomainValidationError.self) {
            try DepositCalculationInput(
                agreement: agreement, opened: CapitalCalculationFixture.date(),
                maturity: CapitalCalculationFixture.date(2), terms: [], cashFlows: [flow])
        }
    }
}

extension DepositCalculationTests {
    @Test func simpleDepositUsesActualDaysAndUserTax() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let agreement = try DepositAgreement(
            metadata: metadata,
            accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money("1000", currency: .usd))
        let start = try CapitalCalculationFixture.date(year: 2025)
        let end = try CapitalCalculationFixture.date()
        let term = try DepositTerms(
            metadata: metadata,
            agreement: ScopedReference(spaceID: metadata.spaceID, id: agreement.id),
            effective: FinancialDateRange(start: start, end: end),
            policy: DepositPolicy(annualRate: ExactDecimal("0.10"), userTaxRate: ExactDecimal("0.10")))
        let input = try DepositCalculationInput(agreement: agreement, opened: start, maturity: end, terms: [term])
        let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: end)
        let result = try DepositEngine.evaluate(input, context: context, currentBasis: context.basis)
        #expect(result.value?.grossInterest.value == ExactRational(try ExactDecimal("100")))
        #expect(result.value?.userTax.value == ExactRational(try ExactDecimal("10")))
        #expect(result.value?.terminal.value == ExactRational(try ExactDecimal("1090")))
        #expect(agreement.receivedInterest.isEmpty)
        #expect(result.context.inputs.count == 2)
    }
    @Test func quarterlyCapitalizationAndFlowBoundariesAreExact() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let agreement = try DepositAgreement(
            metadata: metadata,
            accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money("1000", currency: .usd))
        let start = try CapitalCalculationFixture.date(year: 2025)
        let end = try CapitalCalculationFixture.date()
        let term = try DepositTerms(
            metadata: metadata,
            agreement: ScopedReference(spaceID: metadata.spaceID, id: agreement.id),
            effective: FinancialDateRange(start: start, end: end),
            policy: DepositPolicy(
                annualRate: ExactDecimal("0.12"),
                interest: .compound(capitalization: .monthly(every: 3, day: 1)), dayCount: .thirtyE360))
        let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: end)
        let input = try DepositCalculationInput(agreement: agreement, opened: start, maturity: end, terms: [term])
        let result = try DepositEngine.evaluate(input, context: context, currentBasis: context.basis)
        #expect(result.value?.terminal.value == ExactRational(try ExactDecimal("1125.50881")))
        let daily = try DepositTerms(
            metadata: metadata,
            agreement: ScopedReference(spaceID: metadata.spaceID, id: agreement.id),
            effective: FinancialDateRange(
                start: CapitalCalculationFixture.date(), end: CapitalCalculationFixture.date(3)),
            policy: DepositPolicy(annualRate: ExactDecimal("0.365")))
        let flowed = try DepositCalculationInput(
            agreement: agreement, opened: CapitalCalculationFixture.date(),
            maturity: CapitalCalculationFixture.date(3), terms: [daily],
            cashFlows: [
                DepositCashFlow(date: CapitalCalculationFixture.date(2), money: Money("100", currency: .usd))
            ])
        let flowContext = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(3))
        let flowResult = try DepositEngine.evaluate(flowed, context: flowContext, currentBasis: flowContext.basis)
        #expect(flowResult.value?.terminal.value == ExactRational(try ExactDecimal("1102.1")))
    }
    @Test func earlyCloseReplacementAndFeeRemainScenarios() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let agreement = try DepositAgreement(
            metadata: metadata,
            accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money("1000", currency: .usd))
        let start = try CapitalCalculationFixture.date()
        let maturity = try CapitalCalculationFixture.date(10)
        let policy = try DepositPolicy(
            annualRate: ExactDecimal("0.365"),
            earlyWithdrawal: .replacementAnnualRate(ExactDecimal("0.0365")))
        let term = try DepositTerms(
            metadata: metadata,
            agreement: ScopedReference(spaceID: metadata.spaceID, id: agreement.id),
            effective: FinancialDateRange(start: start, end: maturity), policy: policy)
        let input = try DepositCalculationInput(agreement: agreement, opened: start, maturity: maturity, terms: [term])
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(3))
        let result = try DepositEngine.evaluate(input, context: context, currentBasis: context.basis, closeEarly: true)
        #expect(result.value?.grossInterest.value == ExactRational(try ExactDecimal("0.2")))
        #expect(agreement.principal == (try Money("1000", currency: .usd)))
    }
}
