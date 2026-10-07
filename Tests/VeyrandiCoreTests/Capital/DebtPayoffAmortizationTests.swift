import Testing
import VeyrandiCore

/// Negative amortization: principal plus interest after the proposed payments grows between request dates.
extension DebtPayoffCalculationTests {
    private func run(
        _ fixture: DebtFixture, input: DebtCalculationInput, minimum: String = "0", budget: String = "0",
        feesByDate: [Int: String] = [:], date: Int
    ) throws -> DebtPayoffOutcome {
        let fees = try Dictionary(
            uniqueKeysWithValues: feesByDate.map { (try fixture.day($0.key), try Money($0.value, currency: .usd)) })
        let loan = try DebtPayoffLoan(
            input: input, minimum: Money(minimum, currency: .usd), feesByDate: fees)
        let due = try fixture.day(date)
        let request = try DebtPayoffRequest(
            loans: [loan], dates: [due], budgets: [due: Money(budget, currency: .usd)])
        let context = try fixture.context(cutoff: fixture.day(0))
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        return try #require(result.value)
    }

    @Test func sameDateFeeDoesNotCreateNegativeAmortization() throws {
        let fixture = try DebtFixture(principal: "100")
        let input = try fixture.input(policy: DebtCalculationPolicy(accrual: .interestFree))
        let outcome = try run(fixture, input: input, feesByDate: [2: "5"], date: 2)
        #expect(outcome.remaining[fixture.reference] == (try Money("105", currency: .usd)))
        #expect(outcome.negativeAmortization.isEmpty)
    }

    @Test func acceptedWaiverDoesNotHideGrowth() throws {
        let fixture = try DebtFixture(principal: "100")
        // Principal 100 at 0.365 a year accrues 0.10 a day. The waiver of 50 on day 1 must not offset that growth.
        let waiver = try fixture.noncash(principal: "50", on: 1)
        let input = try fixture.input(terms: [fixture.terms("0.365", from: 0, to: 1)], settlements: [waiver])
        let outcome = try run(fixture, input: input, date: 1)
        #expect(outcome.remainingExact[fixture.reference]?.value == (try exact("50.1")))
        #expect(outcome.negativeAmortization == [fixture.reference])
    }

    @Test func paymentsBelowAccruedInterestSetTheFlagAndLargerOnesDoNot() throws {
        let fixture = try DebtFixture(principal: "1000")
        // 1000 at 0.365 accrues 1 a day, so 10 days cost 10 of interest.
        let input = try fixture.input(terms: [fixture.terms("0.365", from: 0, to: 10)])
        let below = try run(fixture, input: input, minimum: "5", budget: "5", date: 10)
        #expect(below.remaining[fixture.reference] == (try Money("1005", currency: .usd)))
        #expect(below.negativeAmortization == [fixture.reference])
        let above = try run(fixture, input: input, minimum: "20", budget: "20", date: 10)
        #expect(above.remaining[fixture.reference] == (try Money("990", currency: .usd)))
        #expect(above.negativeAmortization.isEmpty)
    }

    @Test func flagDoesNotDependOnDatesBetweenRequestDates() throws {
        let fixture = try DebtFixture(principal: "1000")
        let terms = try fixture.terms("0.365", from: 0, to: 10)
        let plain = try fixture.input(terms: [terms])
        // A waiver of 100 on day 5 and a fee on day 5 add dates between the cutoff and the request date.
        let waiver = try fixture.noncash(principal: "100", on: 5)
        let withWaiver = try fixture.input(terms: [terms], settlements: [waiver])
        for payment in ["5", "20"] {
            let base = try run(fixture, input: plain, minimum: payment, budget: payment, date: 10)
            let split = try run(
                fixture, input: withWaiver, minimum: payment, budget: payment, feesByDate: [5: "5"], date: 10)
            #expect(split.negativeAmortization == base.negativeAmortization)
        }
        // Interest is 9.5 after the waiver: a payment of 5 leaves growth, a payment of 20 does not.
        let small = try run(fixture, input: withWaiver, minimum: "5", budget: "5", feesByDate: [5: "5"], date: 10)
        #expect(small.negativeAmortization == [fixture.reference])
        let large = try run(fixture, input: withWaiver, minimum: "20", budget: "20", feesByDate: [5: "5"], date: 10)
        #expect(large.negativeAmortization.isEmpty)
    }
}
