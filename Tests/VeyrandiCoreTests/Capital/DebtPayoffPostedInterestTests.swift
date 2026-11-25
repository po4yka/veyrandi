import Testing
import VeyrandiCore

struct DebtPayoffPostedInterestTests {
    @Test func minimumIsCappedByThePostedTotalNotByUnpostedInterest() throws {
        let fixture = try DebtFixture(principal: "100")
        let input = try fixture.input(terms: [fixture.terms("0.0146", from: 0, to: 10)])
        let date = try fixture.day(1)
        let request = try DebtPayoffRequest(
            loans: [DebtPayoffLoan(input: input, minimum: Money("200", currency: .usd))], dates: [date],
            budgets: [date: Money("100.00", currency: .usd)])
        let context = try fixture.context(cutoff: fixture.day(0))
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        let outcome = try #require(result.value)
        #expect(result.gaps.isEmpty)
        #expect(outcome.completed)
        #expect(outcome.payments.count == 1)
        #expect(outcome.payments.first?.principal == (try Money("100", currency: .usd)))
        #expect(outcome.payments.first?.interest == (try Money("0", currency: .usd)))
    }
}
