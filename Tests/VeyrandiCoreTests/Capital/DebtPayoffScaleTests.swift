import Testing
import VeyrandiCore

struct DebtPayoffScaleTests {
    /// 4096 request dates every 8th day, and 3000 accepted future waivers of 0.01 on days that are no request date.
    @Test(.timeLimit(.minutes(1))) func manyAcceptedSettlementsKeepPayoffLinear() throws {
        let fixture = try DebtFixture(principal: "1000")
        let waivers = try (0..<3000).map { index in
            try fixture.noncash(principal: "0.01", on: 1 + index * 8 + (index % 7))
        }
        let input = try fixture.input(settlements: waivers, policy: DebtCalculationPolicy(accrual: .interestFree))
        let zero = try Money("0", currency: .usd)
        let dates = try (1...4096).map { try fixture.day($0 * 8) }
        let request = try DebtPayoffRequest(
            loans: [DebtPayoffLoan(input: input, minimum: zero)], dates: dates,
            budgets: Dictionary(uniqueKeysWithValues: dates.map { ($0, zero) }))
        let context = try fixture.context(cutoff: fixture.day(0))
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        let outcome = try #require(result.value)
        #expect(outcome.remaining[fixture.reference] == (try Money("970", currency: .usd)))
        #expect(outcome.payments.isEmpty)
        #expect(result.gaps == ["payoff horizon exhausted"])
    }
}
