import Testing
import VeyrandiCore

struct DebtPayoffBranchTests {
    private func zero() throws -> Money { try Money("0", currency: .usd) }

    private func evaluate(
        _ fixture: DebtFixture, request: DebtPayoffRequest, cutoff: Int = 0
    ) throws -> FinancialCalculationResult<DebtPayoffOutcome> {
        let context = try fixture.context(cutoff: fixture.day(cutoff))
        return try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
    }

    /// 1000 at 0.365 a year owes 10 of interest after 10 days, and the loan opens with a fee of 10.
    private func interestAndFeeInput(_ fixture: DebtFixture) throws -> DebtCalculationInput {
        try fixture.input(
            terms: [fixture.terms("0.365", from: 0, to: 10)],
            policy: DebtCalculationPolicy(initialFees: Money("10", currency: .usd)))
    }

    private func partialPayment(
        order: DebtPaymentOrder
    ) throws -> (payment: DebtPayoffPayment, remaining: Money) {
        let fixture = try DebtFixture(principal: "1000")
        let due = try fixture.day(10)
        let loan = try DebtPayoffLoan(input: interestAndFeeInput(fixture), minimum: Money("5", currency: .usd))
        let request = DebtPayoffRequest(
            loans: [loan], dates: [due], budgets: [due: try Money("5", currency: .usd)], order: order)
        let outcome = try #require(evaluate(fixture, request: request).value)
        return (try #require(outcome.payments.first), try #require(outcome.remaining[fixture.reference]))
    }

    @Test func feesFirstOrderSpendsAPartialPaymentOnFees() throws {
        let result = try partialPayment(order: .feesInterestPrincipal)
        #expect(result.payment.fees == (try Money("5", currency: .usd)))
        #expect(result.payment.interest == (try zero()))
        #expect(result.payment.principal == (try zero()))
        #expect(result.remaining == (try Money("1015", currency: .usd)))
    }

    @Test func interestFirstOrderSpendsAPartialPaymentOnInterest() throws {
        let result = try partialPayment(order: .interestFeesPrincipal)
        #expect(result.payment.interest == (try Money("5", currency: .usd)))
        #expect(result.payment.fees == (try zero()))
        #expect(result.payment.principal == (try zero()))
        #expect(result.remaining == (try Money("1015", currency: .usd)))
    }

    @Test func missingBudgetStopsTheRunWithAGap() throws {
        let fixture = try DebtFixture(principal: "100")
        let input = try fixture.input(policy: DebtCalculationPolicy(accrual: .interestFree))
        let request = try DebtPayoffRequest(
            loans: [DebtPayoffLoan(input: input, minimum: zero())], dates: [fixture.day(2)], budgets: [:])
        let result = try evaluate(fixture, request: request)
        #expect(result.gaps == ["missing payoff budget"])
        #expect(result.value?.completed == false)
    }

    @Test func unpaidDebtAtTheLastDateReportsAnExhaustedHorizon() throws {
        let fixture = try DebtFixture(principal: "100")
        let input = try fixture.input(policy: DebtCalculationPolicy(accrual: .interestFree))
        let due = try fixture.day(2)
        let request = try DebtPayoffRequest(
            loans: [DebtPayoffLoan(input: input, minimum: zero())], dates: [due], budgets: [due: zero()])
        let result = try evaluate(fixture, request: request)
        #expect(result.gaps == ["payoff horizon exhausted"])
        #expect(result.value?.completed == false)
    }

    @Test func infeasibleMinimumStopsTheRunWithoutAHorizonGap() throws {
        let fixture = try DebtFixture(principal: "100")
        let input = try fixture.input(policy: DebtCalculationPolicy(accrual: .interestFree))
        let due = try fixture.day(2)
        let request = try DebtPayoffRequest(
            loans: [DebtPayoffLoan(input: input, minimum: Money("30", currency: .usd))], dates: [due],
            budgets: [due: Money("10", currency: .usd)])
        let result = try evaluate(fixture, request: request)
        #expect(result.gaps == ["infeasible minimum payments"])
        #expect(result.value?.completed == false)
    }

    @Test func loanInACurrencyWithoutARateReportsAMissingFXGap() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(name: "Euro", direction: .owed, principal: Money("100", currency: .eur)))
        let input = try DebtCalculationInput(
            debt: debt, opened: CapitalCalculationFixture.date(),
            policy: DebtCalculationPolicy(accrual: .interestFree))
        let due = try CapitalCalculationFixture.date(2)
        let request = try DebtPayoffRequest(
            loans: [DebtPayoffLoan(input: input, minimum: Money("0", currency: .eur))], dates: [due],
            budgets: [due: Money("10", currency: .usd)])
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date())
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        #expect(result.value == nil)
        #expect(result.gaps == ["missing payoff FX: EUR"])
    }

    @Test func receivableLoanIsRejected() throws {
        let fixture = try DebtFixture(principal: "100", direction: .receivable)
        let input = try fixture.input(policy: DebtCalculationPolicy(accrual: .interestFree))
        let due = try fixture.day(2)
        let request = try DebtPayoffRequest(
            loans: [DebtPayoffLoan(input: input, minimum: zero())], dates: [due], budgets: [due: zero()])
        #expect(throws: DomainValidationError.invalidValue("payoff receivable")) {
            try evaluate(fixture, request: request)
        }
    }

    @Test func priorityMustListEveryLoanOnceAndOnlyOnce() throws {
        let first = try DebtFixture(principal: "100")
        let second = try DebtFixture(principal: "50", space: first.metadata.spaceID)
        let policy = DebtCalculationPolicy(accrual: .interestFree)
        let loans = try [
            DebtPayoffLoan(input: first.input(policy: policy), minimum: zero()),
            DebtPayoffLoan(input: second.input(policy: policy), minimum: zero()),
        ]
        let due = try first.day(2)
        let budgets = [due: try zero()]
        let incomplete = DebtPayoffRequest(
            loans: loans, dates: [due], budgets: budgets, strategy: .priority([first.reference]))
        #expect(throws: DomainValidationError.invalidValue("payoff priority")) {
            try evaluate(first, request: incomplete)
        }
        let duplicate = DebtPayoffRequest(
            loans: loans, dates: [due], budgets: budgets, strategy: .priority([first.reference, first.reference]))
        #expect(throws: DomainValidationError.duplicateIdentity) { try evaluate(first, request: duplicate) }
    }

    @Test func acceptedWaiverAboveWhatIsOwedFails() throws {
        let fixture = try DebtFixture(principal: "100")
        let waiver = try fixture.noncash(principal: "150", on: 2)
        let input = try fixture.input(settlements: [waiver], policy: DebtCalculationPolicy(accrual: .interestFree))
        let due = try fixture.day(2)
        let request = try DebtPayoffRequest(
            loans: [DebtPayoffLoan(input: input, minimum: zero())], dates: [due], budgets: [due: zero()])
        #expect(throws: DomainValidationError.outOfRange("noncash payoff settlement")) {
            try evaluate(fixture, request: request)
        }
    }

    @Test func acceptedPaymentAboveWhatIsOwedBecomesCredit() throws {
        let fixture = try DebtFixture(principal: "100")
        let paid = try fixture.payment(principal: "150", on: 2)
        let input = try fixture.input(
            settlements: [paid.settlement], events: [paid.event], policy: DebtCalculationPolicy(accrual: .interestFree))
        let due = try fixture.day(2)
        let request = try DebtPayoffRequest(
            loans: [DebtPayoffLoan(input: input, minimum: zero())], dates: [due], budgets: [due: zero()])
        let outcome = try #require(evaluate(fixture, request: request).value)
        #expect(outcome.completed)
        #expect(outcome.credits[fixture.reference]?.value == (try exact("50")))
        #expect(outcome.payments.first?.actualSettlement != nil)
    }
}
