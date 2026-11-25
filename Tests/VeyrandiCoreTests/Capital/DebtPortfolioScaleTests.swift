import Testing
import VeyrandiCore

struct DebtPortfolioScaleTests {
    private func manyPaymentsInput(_ fixture: DebtFixture) throws -> DebtCalculationInput {
        let payments = try (1...6000).map { try fixture.payment(principal: "1", on: $0) }
        return try fixture.input(
            settlements: payments.map(\.settlement), events: payments.map(\.event),
            policy: DebtCalculationPolicy(accrual: .interestFree))
    }

    @Test(.timeLimit(.minutes(1))) func manyActualPartsValidateInLinearTime() throws {
        let fixture = try DebtFixture(principal: "10000")
        let input = try manyPaymentsInput(fixture)
        let context = try fixture.context(cutoff: fixture.day(6000))
        let single = try DebtEngine.evaluate(input, context: context, currentBasis: context.basis)
        let portfolio = try DebtEngine.evaluatePortfolio([input], context: context, currentBasis: context.basis)
        let position = try #require(single.value)
        #expect(position.principal.value == (try exact("4000")))
        #expect(portfolio.value?[fixture.reference] == position)
        #expect(portfolio.gaps.isEmpty)
    }
}
