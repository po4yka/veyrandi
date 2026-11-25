import Testing
import VeyrandiCore

struct DebtAccrualTests {
    @Test func midPeriodRateChangeSumsTwoSegmentsWithoutCompounding() throws {
        let fixture = try DebtFixture()
        let input = try fixture.input(terms: [
            fixture.terms("0.10", from: 0, to: 99), fixture.terms("0.20", from: 100, to: 400),
        ])
        let result = try fixture.evaluate(input, cutoff: 200)
        let expected = try exact("6000").divided(by: exact("73"))
        #expect(result.value?.interest.value == expected)
        #expect(result.value?.principal.value == (try exact("1000")))
    }

    @Test func gapBetweenTermsFailsWhilePrincipalAccrues() throws {
        let fixture = try DebtFixture()
        let input = try fixture.input(terms: [
            fixture.terms("0.10", from: 0, to: 30), fixture.terms("0.10", from: 60, to: 400),
        ])
        #expect(throws: DomainValidationError.missingReference("debt rate interval")) {
            try fixture.evaluate(input, cutoff: 100)
        }
    }

    @Test func overlappingTermsFail() throws {
        let fixture = try DebtFixture()
        let input = try fixture.input(terms: [
            fixture.terms("0.10", from: 0, to: 50), fixture.terms("0.20", from: 40, to: 400),
        ])
        #expect(throws: DomainValidationError.invalidValue("overlapping debt terms")) {
            try fixture.evaluate(input, cutoff: 100)
        }
    }

    @Test func noncashWaiverCannotExceedInterestOwedAfterAnOverpaidInterestPayment() throws {
        let fixture = try DebtFixture()
        let paid = try fixture.payment(interest: "15", on: 10)
        let waiver = try fixture.noncash(.waiver, interest: "2", on: 11)
        let input = try fixture.input(
            terms: [fixture.terms("0.365", from: 0, to: 400)], settlements: [paid.settlement, waiver],
            events: [paid.event])
        #expect(throws: DomainValidationError.outOfRange("noncash debt settlement")) {
            try fixture.evaluate(input, cutoff: 11)
        }
    }
}
