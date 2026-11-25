import Testing
import VeyrandiCore

struct DebtPayoffScaleTests {
    @Test(.timeLimit(.minutes(1))) func manyAcceptedSettlementsKeepPayoffLinear() throws {
        let fixture = try DebtFixture(principal: "1000")
        let waivers = try (0..<12000).map { index in
            try fixture.noncash(principal: "0.01", on: 1 + index * 2)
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
        #expect(outcome.remaining[fixture.reference] == (try Money("880", currency: .usd)))
        #expect(outcome.payments.isEmpty)
        #expect(result.gaps == ["payoff horizon exhausted"])
    }

    @Test(.timeLimit(.minutes(1)), arguments: [120, 360])
    func monthlyPaymentsStayFastAndPostWholeMinorUnitsOfInterest(months: Int) throws {
        let fixture = try DebtFixture(principal: "200000")
        let dates = try (1...months).map { month in
            try FinancialDate(year: 2026 + month / 12, month: month % 12 + 1, day: 1)
        }
        let last = try fixture.opened.days(to: #require(dates.last))
        let input = try fixture.input(terms: [fixture.terms("0.065", from: 0, to: last)])
        let payment = try Money("1264.14", currency: .usd)
        let request = try DebtPayoffRequest(
            loans: [DebtPayoffLoan(input: input, minimum: Money("0", currency: .usd))], dates: dates,
            budgets: Dictionary(uniqueKeysWithValues: dates.map { ($0, payment) }))
        let context = try fixture.context(cutoff: fixture.day(0))
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        let outcome = try #require(result.value)
        for posting in outcome.payments {
            #expect(posting.exactInterest.value == ExactRational(posting.interest.amount))
        }
        #expect(outcome.payments[0].interest == (try Money("1104.11", currency: .usd)))
        #expect(outcome.payments[0].principal == (try Money("160.03", currency: .usd)))
        #expect(outcome.payments[1].interest == (try Money("996.46", currency: .usd)))
        #expect(outcome.payments[1].principal == (try Money("267.68", currency: .usd)))
    }
}
