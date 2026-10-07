import Testing
import VeyrandiCore

extension DebtCalculationTests {
    @Test func repaidLoanAccruesNothingAfterItsLastTermEnded() throws {
        let fixture = try DebtFixture(principal: "100")
        let paid = try fixture.payment(principal: "100", on: 10)
        let input = try fixture.input(
            terms: [fixture.terms("0.10", from: 0, to: 30)], settlements: [paid.settlement], events: [paid.event])
        let result = try fixture.evaluate(input, cutoff: 60)
        #expect(result.value?.principal.value == .zero)
        #expect(result.value?.interest.value == (try exact("20").divided(by: exact("73"))))
    }

    @Test func zeroPrincipalDebtWithoutTermsAccruesZero() throws {
        let fixture = try DebtFixture(principal: "0")
        let result = try fixture.evaluate(fixture.input(), cutoff: 30)
        #expect(result.value?.principal.value == .zero)
        #expect(result.value?.interest.value == .zero)
    }

    @Test func portfolioKeepsARepaidLoanAfterItsLastTerm() throws {
        let repaid = try DebtFixture(principal: "100")
        let paid = try repaid.payment(principal: "100", on: 10)
        let first = try repaid.input(
            terms: [repaid.terms("0.10", from: 0, to: 30)], settlements: [paid.settlement], events: [paid.event])
        let zero = try DebtFixture(principal: "0", space: repaid.metadata.spaceID)
        let second = try zero.input()
        let context = try repaid.context(cutoff: repaid.day(60))
        let result = try DebtEngine.evaluatePortfolio([first, second], context: context, currentBasis: context.basis)
        #expect(result.value?[repaid.reference]?.interest.value != nil)
        #expect(result.value?[zero.reference]?.interest.value == .zero)
    }
}
