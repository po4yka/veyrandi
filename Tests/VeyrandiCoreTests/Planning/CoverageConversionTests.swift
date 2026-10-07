import Testing
import VeyrandiCore

struct CoverageConversionTests {
    @Test func sameCurrencyCoverageCannotInventObligationValue() throws {
        #expect(throws: DomainValidationError.self) {
            try CoverageAmounts(
                obligationMoney: Money("300", currency: .eur), actualMoney: Money("299", currency: .eur))
        }
    }
}

extension CoverageConversionTests {
    @Test func crossCurrencyCoverageRetainsAndChecksRateBasis() throws {
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.9"),
            provenance: RateProvenance(source: "User", date: date))
        let amounts = try CoverageAmounts(
            obligationMoney: Money("90", currency: .eur), actualMoney: Money("100", currency: .usd), exchangeRate: rate)
        #expect(amounts.exchangeRate?.provenance.source == "User")
        #expect(throws: DomainValidationError.self) {
            try CoverageAmounts(
                obligationMoney: Money("91", currency: .eur), actualMoney: Money("100", currency: .usd),
                exchangeRate: rate)
        }
        #expect(throws: DomainValidationError.self) {
            try CoverageAmounts(obligationMoney: Money("90", currency: .eur), actualMoney: Money("100", currency: .usd))
        }
    }
}

extension CoverageConversionTests {
    func rate(_ source: Currency, _ destination: Currency, _ value: String) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: CurrencyPair(source: source, destination: destination), rate: ExactDecimal(value),
            provenance: RateProvenance(source: "User", date: FinancialDate(year: 2026, month: 10, day: 3)))
    }

    @Test func coverageErrorsNameTheBrokenRule() throws {
        let eur300 = try Money("300", currency: .eur)
        // Same currency: an unequal amount is invalid. A rate cannot exist for one currency.
        #expect(throws: DomainValidationError.invalidValue("same-currency coverage")) {
            try CoverageAmounts(obligationMoney: eur300, actualMoney: Money("299", currency: .eur))
        }
        #expect(throws: DomainValidationError.invalidValue("same currency conversion")) {
            try rate(.eur, .eur, "1")
        }
        // Different currencies need a rate for exactly this pair.
        let usd100 = try Money("100", currency: .usd)
        #expect(throws: DomainValidationError.currencyMismatch) {
            try CoverageAmounts(obligationMoney: Money("90", currency: .eur), actualMoney: usd100)
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try CoverageAmounts(
                obligationMoney: Money("90", currency: .eur), actualMoney: usd100, exchangeRate: rate(.eur, .usd, "0.9")
            )
        }
    }

    @Test func wideProductsConvertThroughTheExactRationalPath() throws {
        let rate = try rate(.usd, .eur, "1.234567890123456789012")
        let source = try Money("12345678901234567890.12", currency: .usd)
        // Exact product 15241578753238836750.48681..., rounded half even to two places.
        let accepted = try CoverageAmounts(
            obligationMoney: Money("15241578753238836750.49", currency: .eur), actualMoney: source, exchangeRate: rate)
        #expect(accepted.obligationMoney.amount == (try ExactDecimal("15241578753238836750.49")))
        #expect(throws: DomainValidationError.invalidValue("converted coverage")) {
            try CoverageAmounts(
                obligationMoney: Money("15241578753238836750.48", currency: .eur), actualMoney: source,
                exchangeRate: rate)
        }
    }
}
