import Testing
import VeyrandiCore

/// Deposit scenarios through `DepositEngine.evaluate`, with hand-computed expectations.
struct DepositScenarioTests {
    struct Scenario {
        let metadata: RecordMetadata
        let agreement: DepositAgreement
        let input: DepositCalculationInput

        func evaluate(
            cutoff: FinancialDate, closeEarly: Bool = false
        ) throws -> FinancialCalculationResult<DepositScenario> {
            let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: cutoff)
            return try DepositEngine.evaluate(
                input, context: context, currentBasis: context.basis, closeEarly: closeEarly)
        }
    }

    /// A deposit of `principal` USD opened on 2026-01-01 with one term over `[opened, maturity]`.
    static func scenario(
        principal: String = "1000", policy: DepositPolicy, maturityDay: Int = 10, cashFlows: [DepositCashFlow] = []
    ) throws -> Scenario {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let agreement = try DepositAgreement(
            metadata: metadata, accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money(principal, currency: .usd))
        let opened = try CapitalCalculationFixture.date()
        let maturity = try CapitalCalculationFixture.date(maturityDay)
        let term = try DepositTerms(
            metadata: metadata, agreement: ScopedReference(spaceID: metadata.spaceID, id: agreement.id),
            effective: FinancialDateRange(start: opened, end: maturity), policy: policy)
        let input = try DepositCalculationInput(
            agreement: agreement, opened: opened, maturity: maturity, terms: [term], cashFlows: cashFlows)
        return Scenario(metadata: metadata, agreement: agreement, input: input)
    }

    @Test func closeEarlyAtOrAfterMaturityIsNotAnEarlyClose() throws {
        let policy = try DepositPolicy(
            annualRate: ExactDecimal("0.365"), earlyWithdrawal: .fee(Money("5", currency: .usd)))
        let scenario = try Self.scenario(policy: policy)
        for cutoff in [10, 12] {
            let value = try #require(
                scenario.evaluate(cutoff: CapitalCalculationFixture.date(cutoff), closeEarly: true).value)
            #expect(value.earlyClose == false)
            #expect(value.earlyFee.value == .zero)
            // 1000 at 0.365 earns 1 a day for the 9 days from day 1 to day 10, and nothing is deducted.
            #expect(value.terminal.value == (try exact("1009")))
        }
        let early = try #require(
            scenario.evaluate(cutoff: CapitalCalculationFixture.date(4), closeEarly: true).value)
        #expect(early.earlyClose == true)
        #expect(early.earlyFee.value == (try exact("5")))
        // 3 days of interest less the fee of 5.
        #expect(early.terminal.value == (try exact("998")))
    }
}
