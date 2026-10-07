import Testing
import VeyrandiCore

extension DebtCalculationTests {
    private var interestFree: DebtCalculationPolicy { DebtCalculationPolicy(accrual: .interestFree) }

    @Test func feeChargedAfterOpeningCanBeWaived() throws {
        let fixture = try DebtFixture()
        let waiver = try fixture.noncash(.waiver, fees: "25", on: 20)
        let input = try fixture.input(settlements: [waiver], fees: [fixture.fee("25", on: 10)], policy: interestFree)
        let result = try fixture.evaluate(input, cutoff: 20)
        #expect(result.value?.fees.value == .zero)
        #expect(result.value?.waived.value == (try exact("25")))
    }

    @Test func feeIsChargedBeforeSameDayPayment() throws {
        let fixture = try DebtFixture()
        let paid = try fixture.payment(fees: "25", on: 10)
        let input = try fixture.input(
            settlements: [paid.settlement], events: [paid.event], fees: [fixture.fee("25", on: 10)],
            policy: interestFree)
        let result = try fixture.evaluate(input, cutoff: 10)
        #expect(result.value?.fees.value == .zero)
        #expect(result.value?.paid.value == (try exact("25")))
        #expect(result.value?.overpayment.value == .zero)
    }

    @Test func feesAddToInitialFeesAndLaterChargesWaitForTheirDate() throws {
        let fixture = try DebtFixture()
        let policy = DebtCalculationPolicy(accrual: .interestFree, initialFees: try Money("5", currency: .usd))
        let input = try fixture.input(fees: [fixture.fee("25", on: 10), fixture.fee("7.50", on: 30)], policy: policy)
        #expect(try fixture.evaluate(input, cutoff: 9).value?.fees.value == (try exact("5")))
        #expect(try fixture.evaluate(input, cutoff: 10).value?.fees.value == (try exact("30")))
        #expect(try fixture.evaluate(input, cutoff: 40).value?.fees.value == (try exact("37.5")))
    }

    @Test func feeDatedBeforeOpeningOrInAnotherCurrencyFails() throws {
        let fixture = try DebtFixture()
        let early = try fixture.input(fees: [fixture.fee("25", on: -1)], policy: interestFree)
        #expect(throws: DomainValidationError.invalidValue("debt fee date")) { try fixture.evaluate(early, cutoff: 5) }
        let euro = try DatedDebtFee(date: fixture.day(2), amount: Money("25", currency: .eur))
        let foreign = try fixture.input(fees: [euro], policy: interestFree)
        #expect(throws: DomainValidationError.currencyMismatch) { try fixture.evaluate(foreign, cutoff: 5) }
    }

    @Test func feeChargesRejectNegativeAndSubMinorAmounts() throws {
        let fixture = try DebtFixture()
        let date = try fixture.day(1)
        #expect(throws: DomainValidationError.self) {
            try DatedDebtFee(date: date, amount: Money("-1", currency: .usd))
        }
        #expect(throws: DomainValidationError.precisionLoss) {
            try DatedDebtFee(date: date, amount: Money("1.005", currency: .usd))
        }
    }
}
