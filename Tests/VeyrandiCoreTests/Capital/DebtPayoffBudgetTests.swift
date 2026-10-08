import Testing
import VeyrandiCore

/// The budget of a request date covers the accepted payments dated on it.
struct DebtPayoffBudgetTests {
    private func evaluate(
        acceptedPrincipal: String, minimum: String, budget: String
    ) throws -> (DebtFixture, FinancialCalculationResult<DebtPayoffOutcome>) {
        let fixture = try DebtFixture(principal: "300")
        let paid = try fixture.payment(principal: acceptedPrincipal, on: 2)
        let input = try fixture.input(
            settlements: [paid.settlement], events: [paid.event],
            policy: DebtCalculationPolicy(accrual: .interestFree))
        let due = try fixture.day(2)
        let loan = try DebtPayoffLoan(input: input, minimum: Money(minimum, currency: .usd))
        let request = try DebtPayoffRequest(loans: [loan], dates: [due], budgets: [due: Money(budget, currency: .usd)])
        let context = try fixture.context(cutoff: fixture.day(0))
        return (fixture, try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis))
    }

    @Test func acceptedPaymentLeavesLessOfTheBudgetForProposals() throws {
        let (fixture, result) = try evaluate(acceptedPrincipal: "60", minimum: "30", budget: "100")
        let outcome = try #require(result.value)
        // 60 accepted plus 40 proposed is the whole budget of 100: the loan falls from 300 to 200.
        #expect(outcome.remaining[fixture.reference] == (try Money("200", currency: .usd)))
        // The minimum of 30 and the extra 10 are the two proposed payments.
        let proposed = outcome.payments.filter { $0.actualSettlement == nil }.map(\.principal)
        #expect(proposed == [try Money("30", currency: .usd), try Money("10", currency: .usd)])
        #expect(result.gaps == ["payoff horizon exhausted"])
    }

    @Test func acceptedPaymentAboveTheBudgetLeavesNoRoomForMinimums() throws {
        let (fixture, result) = try evaluate(acceptedPrincipal: "150", minimum: "30", budget: "100")
        #expect(result.gaps == ["infeasible minimum payments"])
        #expect(result.value?.remaining[fixture.reference] == (try Money("150", currency: .usd)))
        #expect(result.value?.payments.count == 1)
    }

    @Test func acceptedPaymentAboveTheBudgetIsNotAGapWhenNoMinimumIsDue() throws {
        let (fixture, result) = try evaluate(acceptedPrincipal: "150", minimum: "0", budget: "100")
        #expect(result.gaps == ["payoff horizon exhausted"])
        #expect(result.value?.remaining[fixture.reference] == (try Money("150", currency: .usd)))
    }
}
