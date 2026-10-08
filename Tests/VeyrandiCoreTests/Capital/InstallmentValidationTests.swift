import Testing
import VeyrandiCore

struct InstallmentValidationTests {
    private func dates(_ days: [Int]) throws -> [FinancialDate] {
        try days.map { try CapitalCalculationFixture.date($0) }
    }

    private func usd(_ amount: String) throws -> Money { try Money(amount, currency: .usd) }

    @Test func scheduleRejectsUnorderedAndDuplicateDates() throws {
        for days in [[2, 1, 3], [1, 2, 2]] {
            #expect(throws: DomainValidationError.invalidValue("installment dates")) {
                try InstallmentEngine.schedule(purchase: usd("100"), dates: dates(days))
            }
        }
        #expect(throws: DomainValidationError.invalidValue("installment dates")) {
            try InstallmentEngine.schedule(purchase: usd("100"), dates: [])
        }
    }

    @Test func scheduleInterestAndFeesMustMatchTheDates() throws {
        #expect(throws: DomainValidationError.invalidValue("installment interest")) {
            try InstallmentEngine.schedule(purchase: usd("100"), dates: dates([1, 2, 3]), interest: [usd("1")])
        }
        #expect(throws: DomainValidationError.invalidValue("installment fees")) {
            try InstallmentEngine.schedule(purchase: usd("100"), dates: dates([1, 2, 3]), fees: [usd("1")])
        }
    }

    @Test func scheduleInterestAndFeesMustUseTheCurrencyAndBeNonnegative() throws {
        let days = try dates([1, 2])
        #expect(throws: DomainValidationError.currencyMismatch) {
            try InstallmentEngine.schedule(
                purchase: usd("100"), dates: days, interest: [usd("1"), Money("1", currency: .eur)])
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try InstallmentEngine.schedule(
                purchase: usd("100"), dates: days, fees: [usd("1"), Money("1", currency: .eur)])
        }
        #expect(throws: DomainValidationError.outOfRange("negative amount")) {
            try InstallmentEngine.schedule(purchase: usd("100"), dates: days, interest: [usd("1"), usd("-1")])
        }
        #expect(throws: DomainValidationError.outOfRange("negative amount")) {
            try InstallmentEngine.schedule(purchase: usd("100"), dates: days, fees: [usd("1"), usd("-1")])
        }
    }

    @Test func scheduleRejectsAPurchaseBelowOneMinorUnitPerInstallment() throws {
        #expect(throws: DomainValidationError.invalidValue("installment equal share")) {
            try InstallmentEngine.schedule(purchase: usd("0.02"), dates: dates([1, 2, 3]))
        }
        #expect(throws: DomainValidationError.invalidValue("installment equal share")) {
            try InstallmentEngine.schedule(
                purchase: Money("2", currency: Currency(code: "JPY")), dates: dates([1, 2, 3]))
        }
        let exact = try InstallmentEngine.schedule(purchase: usd("0.03"), dates: dates([1, 2, 3]))
        #expect(exact.map(\.principal.amount) == (try ["0.01", "0.01", "0.01"].map(ExactDecimal.init)))
        let residual = try InstallmentEngine.schedule(purchase: usd("0.05"), dates: dates([1, 2, 3]))
        #expect(residual.map(\.principal.amount) == (try ["0.01", "0.01", "0.03"].map(ExactDecimal.init)))
    }

    @Test func scheduleInterestAndFeesMustUseEntryPrecision() throws {
        let days = try dates([1, 2])
        #expect(throws: DomainValidationError.precisionLoss) {
            try InstallmentEngine.schedule(purchase: usd("100"), dates: days, interest: [usd("1"), usd("0.001")])
        }
        #expect(throws: DomainValidationError.precisionLoss) {
            try InstallmentEngine.schedule(purchase: usd("100"), dates: days, fees: [usd("0.005"), usd("1")])
        }
    }

    @Test func scheduleKeepsInterestAndFeesApartInEveryLine() throws {
        let lines = try InstallmentEngine.schedule(
            purchase: usd("100"), dates: dates([1, 2]), interest: [usd("3"), usd("2")], fees: [usd("0"), usd("1.50")])
        #expect(lines.map(\.interest.amount) == (try ["3", "2"].map(ExactDecimal.init)))
        #expect(lines.map(\.fees.amount) == (try ["0", "1.50"].map(ExactDecimal.init)))
        #expect(try lines.map { try $0.total.amount } == (try ["53", "53.50"].map(ExactDecimal.init)))
    }

    @Test func amortizationRejectsUnorderedDuplicateAndMismatchedPeriods() throws {
        for days in [[2, 1], [1, 1]] {
            #expect(throws: DomainValidationError.outOfRange("amortization periods")) {
                try InstallmentEngine.amortization(
                    principal: usd("100"), periodRate: ExactDecimal("0.01"), dates: dates(days))
            }
        }
        #expect(throws: DomainValidationError.outOfRange("amortization periods")) {
            try InstallmentEngine.amortization(
                principal: usd("100"), periodRate: ExactDecimal("0.01"), dates: dates([1, 2, 3]), fees: [usd("1")])
        }
    }

    @Test func amortizationFeesMustUseTheCurrencyAndEntryPrecision() throws {
        let days = try dates([1, 2])
        #expect(throws: DomainValidationError.currencyMismatch) {
            try InstallmentEngine.amortization(
                principal: usd("100"), periodRate: ExactDecimal("0.01"), dates: days,
                fees: [usd("1"), Money("1", currency: .eur)])
        }
        #expect(throws: DomainValidationError.outOfRange("negative amount")) {
            try InstallmentEngine.amortization(
                principal: usd("100"), periodRate: ExactDecimal("0.01"), dates: days, fees: [usd("1"), usd("-1")])
        }
        #expect(throws: DomainValidationError.precisionLoss) {
            try InstallmentEngine.amortization(
                principal: usd("100"), periodRate: ExactDecimal("0.01"), dates: days, fees: [usd("1"), usd("0.001")])
        }
    }
}
