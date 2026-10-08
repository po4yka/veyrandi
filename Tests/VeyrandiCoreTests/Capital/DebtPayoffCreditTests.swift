import Testing
import VeyrandiCore

extension DebtPayoffCalculationTests {
    /// Principal 100 at 0.365 a year accrues 0.10 a day. The day 1 payment of 5.10 for interest overpays by 5.00.
    @Test func overpaidInterestIsOneCreditThatPayoffAndPositionShare() throws {
        let fixture = try DebtFixture(principal: "100")
        let paid = try fixture.payment(interest: "5.10", on: 1)
        let input = try fixture.input(
            terms: [fixture.terms("0.365", from: 0, to: 3)], settlements: [paid.settlement], events: [paid.event])
        let cutoff = try fixture.context(cutoff: fixture.day(1))
        let position = try #require(
            DebtEngine.evaluate(input, context: cutoff, currentBasis: cutoff.basis).value)
        #expect(position.interest.value == (try exact("0")))
        #expect(position.fees.value == (try exact("0")))
        #expect(position.overpayment.value == (try exact("5")))

        let zero = try Money("0", currency: .usd)
        let date = try fixture.day(3)
        let request = try DebtPayoffRequest(
            loans: [DebtPayoffLoan(input: input, minimum: zero)], dates: [date], budgets: [date: zero])
        let result = try DebtPayoffEngine.evaluate(request, context: cutoff, currentBasis: cutoff.basis)
        let outcome = try #require(result.value)
        #expect(outcome.credits[fixture.reference]?.value == position.overpayment.value)
        // Later interest is charged in full: 100 * 0.365 * 2 / 365 = 0.20. The credit does not offset it.
        #expect(outcome.remainingExact[fixture.reference]?.value == (try exact("100.2")))
    }
}
