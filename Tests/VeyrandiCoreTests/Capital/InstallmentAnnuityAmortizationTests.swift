import Testing
import VeyrandiCore

/// Long annuity terms. The expected payments come from a 200-digit decimal calculation outside the project:
/// payment = principal * i * (1 + i)^n / ((1 + i)^n - 1), rounded half-even to cents.
struct AnnuityPrecisionAmortizationTests {
    private func monthlyDates(_ count: Int) throws -> [FinancialDate] {
        try (0..<count).map { try FinancialDate(year: 2026 + $0 / 12, month: $0 % 12 + 1, day: 1) }
    }

    private func schedule(_ principal: String, rate: String, periods: Int) throws -> [AmortizationInstallment] {
        try InstallmentEngine.amortization(
            principal: Money(principal, currency: .usd), periodRate: ExactDecimal(rate), dates: monthlyDates(periods))
    }

    @Test(
        .timeLimit(.minutes(1)),
        arguments: [
            ("0.004167", "1342.12"), ("0.00416667", "1342.05"), ("0.004166666667", "1342.05"),
            ("0.0042", "1348.17"),
        ])
    func thirtyYearMonthlyTermReturnsTheRoundedAnnuityPayment(rate: String, payment: String) throws {
        let lines = try schedule("250000", rate: rate, periods: 360)
        #expect(lines.count == 360)
        #expect(try lines[0].payment.amount == (try ExactDecimal(payment)))
        #expect(try lines[358].payment.amount == (try ExactDecimal(payment)))
    }

    @Test(.timeLimit(.minutes(1)))
    func thirtyYearTermConservesPrincipalAndEndsAtZero() throws {
        let lines = try schedule("250000", rate: "0.0042", periods: 360)
        let repaid = try lines.reduce(Money("0", currency: .usd)) { try $0.adding($1.principal) }
        #expect(repaid.amount == (try ExactDecimal("250000")))
        #expect(lines[359].remainingPrincipal.isZero)
        #expect(lines.allSatisfy { !$0.principal.isNegative })
    }

    @Test(.timeLimit(.minutes(1)))
    func fortyYearTermWithATenDecimalRateCompletes() throws {
        let lines = try schedule("250000", rate: "0.0041666667", periods: 480)
        #expect(lines.count == 480)
        #expect(try lines[0].payment.amount == (try ExactDecimal("1205.49")))
        #expect(lines[479].remainingPrincipal.isZero)
    }

    @Test(.timeLimit(.minutes(1)))
    func theLongestAllowedTermSettlesTheWholePrincipal() throws {
        let lines = try InstallmentEngine.amortization(
            principal: Money("1000", currency: .usd), periodRate: ExactDecimal("0.01"),
            dates: (0..<4096).map { try FinancialDate(year: 2026, month: 1, day: 1).adding(days: $0) })
        #expect(lines.count == 4096)
        #expect(lines[4095].remainingPrincipal.isZero)
        #expect(try lines[0].payment.amount == (try ExactDecimal("10")))
    }

    /// 0.05 over 10 periods gives a payment of 0.005, which rounds half-even to 0.00.
    @Test func aRegularPaymentThatRoundsToZeroIsRejected() throws {
        #expect(throws: DomainValidationError.invalidValue("installment equal share")) {
            try schedule("0.05", rate: "0", periods: 10)
        }
        let lines = try schedule("0.10", rate: "0", periods: 10)
        #expect(try lines.allSatisfy { try $0.payment.amount == (try ExactDecimal("0.01")) })
    }

    @Test func aRateWithMoreThanTwelveDecimalsIsRejectedWithAClearError() throws {
        #expect(throws: DomainValidationError.outOfRange("amortization rate scale")) {
            try schedule("250000", rate: "0.0041666666667", periods: 360)
        }
        #expect(throws: DomainValidationError.outOfRange("amortization rate scale")) {
            try schedule("250000", rate: "0.004166666666666666666666666666666667", periods: 360)
        }
    }
}
