import Testing
import VeyrandiCore

/// Interest of a non-additive 30/360 day count must not depend on dates that change no balance.
extension DebtPayoffCalculationTests {
    private func payoff(
        _ fixture: DebtFixture, dayCount: DepositDayCount, opened: Int, dates: [Int], budgets: [Int: String] = [:]
    ) throws -> ExactRational {
        let input = try fixture.input(
            terms: [fixture.terms("0.36", from: opened, to: dates.last ?? opened)], opened: opened,
            policy: DebtCalculationPolicy(dayCount: dayCount))
        let loan = try DebtPayoffLoan(input: input, minimum: Money("0", currency: .usd))
        let request = try DebtPayoffRequest(
            loans: [loan], dates: dates.map { try fixture.day($0) },
            budgets: Dictionary(
                uniqueKeysWithValues: dates.map { ($0, budgets[$0] ?? "0") }.map {
                    (try fixture.day($0.0), try Money($0.1, currency: .usd))
                }))
        let context = try fixture.context(cutoff: fixture.day(opened))
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        return try #require(result.value?.remainingExact[fixture.reference]?.value)
    }

    /// 1000 at 0.36: one 30/360 day costs exactly 1.
    @Test func zeroEffectDateDoesNotChangeThirty360ISDAInterest() throws {
        let fixture = try DebtFixture(principal: "1000")
        // Jan 15 to Feb 28 is 43 days. Through Jan 31 it would be 16 + 28 = 44 days.
        let whole = try payoff(fixture, dayCount: .thirty360ISDA, opened: 14, dates: [58])
        let split = try payoff(fixture, dayCount: .thirty360ISDA, opened: 14, dates: [30, 58])
        #expect(whole == (try exact("1043")))
        #expect(split == whole)
    }

    @Test func zeroEffectDateDoesNotChangeThirtyU360Interest() throws {
        let fixture = try DebtFixture(principal: "1000")
        // Jan 1 to Apr 30 is 119 days. Through Mar 31 it would be 90 + 30 = 120 days.
        let whole = try payoff(fixture, dayCount: .thirtyU360, opened: 0, dates: [119])
        let split = try payoff(fixture, dayCount: .thirtyU360, opened: 0, dates: [89, 119])
        #expect(whole == (try exact("1119")))
        #expect(split == whole)
    }

    @Test func paymentOnTheMiddleDateSplitsTheSegment() throws {
        let fixture = try DebtFixture(principal: "1000")
        // Jan 15 to Jan 31 is 16 days: interest 16. The payment 100 leaves principal 916.
        // Jan 31 to Feb 28 is 28 days: 916 * 0.36 * 28 / 360 = 25.648.
        let remaining = try payoff(
            fixture, dayCount: .thirty360ISDA, opened: 14, dates: [30, 58], budgets: [30: "100"])
        #expect(remaining == (try exact("941.648")))
    }

    @Test func recordedAndScenarioFeesOnTheSameDateAddUp() throws {
        let fixture = try DebtFixture(principal: "100")
        let input = try fixture.input(
            fees: [fixture.fee("5", on: 2)], policy: DebtCalculationPolicy(accrual: .interestFree))
        let zero = try Money("0", currency: .usd)
        let date = try fixture.day(2)
        let loan = try DebtPayoffLoan(
            input: input, minimum: zero, feesByDate: [date: Money("3", currency: .usd)])
        let request = DebtPayoffRequest(loans: [loan], dates: [date], budgets: [date: zero])
        let context = try fixture.context(cutoff: fixture.day(0))
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        #expect(result.value?.remaining[fixture.reference] == (try Money("108", currency: .usd)))
    }
}
