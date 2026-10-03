import CostOfLifeCore
import Testing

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
