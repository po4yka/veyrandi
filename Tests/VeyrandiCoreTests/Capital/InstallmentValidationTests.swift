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

    @Test func scheduleChargesMustMatchTheDatesAndTheCurrency() throws {
        #expect(throws: DomainValidationError.invalidValue("installment charges")) {
            try InstallmentEngine.schedule(purchase: usd("100"), dates: dates([1, 2, 3]), charges: [usd("1")])
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try InstallmentEngine.schedule(
                purchase: usd("100"), dates: dates([1, 2]), charges: [usd("1"), Money("1", currency: .eur)])
        }
        #expect(throws: DomainValidationError.outOfRange("negative amount")) {
            try InstallmentEngine.schedule(purchase: usd("100"), dates: dates([1, 2]), charges: [usd("1"), usd("-1")])
        }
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
