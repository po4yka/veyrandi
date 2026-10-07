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

extension DebtCalculationTests {
    @Test func interestPaidAboveOwedBecomesCreditAndDoesNotBlockAPrincipalWriteOff() throws {
        let fixture = try DebtFixture()
        // 1000 at 0.365 ACT/365 accrues 10 by day 10. The payment covers principal 600 and interest 15.
        let paid = try fixture.payment(principal: "600", interest: "15", on: 10)
        let writeOff = try fixture.noncash(.writeOff, principal: "400", on: 11)
        let input = try fixture.input(
            terms: [fixture.terms("0.365", from: 0, to: 400)], settlements: [paid.settlement, writeOff],
            events: [paid.event])
        let afterPayment = try fixture.evaluate(input, cutoff: 10).value
        #expect(afterPayment?.interest.value == .zero)
        #expect(afterPayment?.overpayment.value == (try exact("5")))
        // Later accrual starts from zero: 400 * 0.365 / 365 = 0.4 for day 10.
        let result = try fixture.evaluate(input, cutoff: 11).value
        #expect(result?.principal.value == .zero)
        #expect(result?.interest.value == (try exact("0.4")))
        #expect(result?.overpayment.value == (try exact("5")))
        #expect(result?.writtenOff.value == (try exact("400")))
    }

    @Test func feesPaidAboveOwedBecomeCreditAndStayNonnegative() throws {
        let fixture = try DebtFixture()
        let paid = try fixture.payment(fees: "12", on: 5)
        let waiver = try fixture.noncash(.waiver, principal: "1", on: 6)
        let policy = DebtCalculationPolicy(accrual: .interestFree, initialFees: try Money("10", currency: .usd))
        let input = try fixture.input(settlements: [paid.settlement, waiver], events: [paid.event], policy: policy)
        let result = try fixture.evaluate(input, cutoff: 6).value
        #expect(result?.fees.value == .zero)
        #expect(result?.overpayment.value == (try exact("2")))
        #expect(result?.principal.value == (try exact("999")))
    }

    @Test func overpaymentCreditAddsUpAcrossPortionsAndDates() throws {
        let fixture = try DebtFixture(principal: "100")
        let first = try fixture.payment(principal: "110", on: 1)
        let second = try fixture.payment(fees: "4", on: 2)
        let input = try fixture.input(
            settlements: [first.settlement, second.settlement], events: [first.event, second.event],
            policy: DebtCalculationPolicy(accrual: .interestFree))
        let result = try fixture.evaluate(input, cutoff: 2).value
        #expect(result?.overpayment.value == (try exact("14")))
        #expect(result?.principal.value == .zero)
        #expect(result?.interest.value == .zero)
        #expect(result?.fees.value == .zero)
    }
}
