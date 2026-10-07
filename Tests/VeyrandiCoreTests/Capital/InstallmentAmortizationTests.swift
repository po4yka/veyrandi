import Testing
import VeyrandiCore

/// Annuity schedules with hand-computed expectations. The period rate is effective per payment period.
struct AmortizationTests {
    private func dates(_ count: Int) throws -> [FinancialDate] {
        try (1...count).map { try CapitalCalculationFixture.date($0) }
    }

    private func amounts(_ values: [String]) throws -> [ExactDecimal] { try values.map(ExactDecimal.init) }

    private func schedule(
        _ principal: Money, rate: String, periods: Int, fees: [Money] = []
    ) throws -> [AmortizationInstallment] {
        try InstallmentEngine.amortization(
            principal: principal, periodRate: ExactDecimal(rate), dates: dates(periods), fees: fees)
    }

    @Test func zeroDecimalCurrencyRoundsEachPeriodToWholeUnits() throws {
        let lines = try schedule(Money("1000", currency: Currency(code: "JPY")), rate: "0.01", periods: 3)
        // The annuity is 340.02 and rounds to 340. Interest is 10, 6.7 -> 7 and 3.37 -> 3.
        #expect(lines.map(\.interest.amount) == (try amounts(["10", "7", "3"])))
        #expect(lines.map(\.principal.amount) == (try amounts(["330", "333", "337"])))
        #expect(lines.map(\.remainingPrincipal.amount) == (try amounts(["670", "337", "0"])))
        #expect(try lines.map { try $0.payment.amount } == (try amounts(["340", "340", "340"])))
    }

    @Test func threeDecimalCurrencyKeepsThreeDigitsAndSettlesTheRemainderLast() throws {
        let lines = try schedule(Money("1000", currency: Currency(code: "KWD")), rate: "0.005", periods: 4)
        // The annuity is 253.13279... and rounds to 253.133. The last payment is 253.131.
        #expect(lines.map(\.interest.amount) == (try amounts(["5", "3.759", "2.512", "1.259"])))
        #expect(lines.map(\.principal.amount) == (try amounts(["248.133", "249.374", "250.621", "251.872"])))
        #expect(
            lines.map(\.remainingPrincipal.amount) == (try amounts(["751.867", "502.493", "251.872", "0"])))
        #expect(
            try lines.map { try $0.payment.amount } == (try amounts(["253.133", "253.133", "253.133", "253.131"])))
    }

    @Test func singlePeriodRepaysThePrincipalWithOneInterestCharge() throws {
        let lines = try schedule(Money("100", currency: .usd), rate: "0.05", periods: 1)
        #expect(lines.count == 1)
        #expect(lines[0].interest.amount == (try ExactDecimal("5")))
        #expect(lines[0].principal.amount == (try ExactDecimal("100")))
        #expect(try lines[0].payment.amount == (try ExactDecimal("105")))
        #expect(lines[0].remainingPrincipal.isZero)
    }

    @Test func veryHighPeriodRateStillRepaysEveryPeriodAndSettlesOnTheLastOne() throws {
        let lines = try schedule(Money("100", currency: .usd), rate: "5", periods: 3)
        // The annuity is 502.3255... and rounds to 502.33; interest is 500, 488.35 and 418.45.
        #expect(lines.map(\.interest.amount) == (try amounts(["500", "488.35", "418.45"])))
        #expect(lines.map(\.principal.amount) == (try amounts(["2.33", "13.98", "83.69"])))
        #expect(lines.map(\.remainingPrincipal.amount) == (try amounts(["97.67", "83.69", "0"])))
        #expect(try lines.map { try $0.payment.amount } == (try amounts(["502.33", "502.33", "502.14"])))
    }

    @Test func feesAddToThePaymentWithoutChangingTheBalance() throws {
        let fees = try ["1", "0", "2.50"].map { try Money($0, currency: .usd) }
        let lines = try schedule(Money("100", currency: .usd), rate: "0", periods: 3, fees: fees)
        #expect(lines.map(\.fees.amount) == (try amounts(["1", "0", "2.50"])))
        #expect(lines.map(\.interest.amount) == (try amounts(["0", "0", "0"])))
        #expect(lines.map(\.principal.amount) == (try amounts(["33.33", "33.33", "33.34"])))
        #expect(lines.map(\.remainingPrincipal.amount) == (try amounts(["66.67", "33.34", "0"])))
        #expect(try lines.map { try $0.payment.amount } == (try amounts(["34.33", "33.33", "35.84"])))
    }

    @Test func degenerateInputsAreRejected() throws {
        let usd = try Money("100", currency: .usd)
        #expect(throws: DomainValidationError.outOfRange("amortization periods")) {
            try InstallmentEngine.amortization(principal: usd, periodRate: ExactDecimal("0.01"), dates: [])
        }
        #expect(throws: DomainValidationError.outOfRange("amortization periods")) {
            try InstallmentEngine.amortization(principal: usd, periodRate: ExactDecimal("-0.01"), dates: dates(2))
        }
        var start = try CapitalCalculationFixture.date()
        var many: [FinancialDate] = []
        for _ in 0..<4097 {
            many.append(start)
            start = try start.adding(days: 1)
        }
        #expect(throws: DomainValidationError.outOfRange("amortization periods")) {
            try InstallmentEngine.amortization(principal: usd, periodRate: .zero, dates: many)
        }
        #expect(throws: DomainValidationError.self) {
            try InstallmentEngine.amortization(
                principal: Money("0", currency: .usd), periodRate: .zero, dates: dates(2))
        }
        #expect(throws: DomainValidationError.precisionLoss) {
            try InstallmentEngine.amortization(
                principal: Money("100.001", currency: .usd), periodRate: .zero, dates: dates(2))
        }
    }
}
