import Testing
import VeyrandiCore

struct MoneyCalculationTests {
    @Test func moneyQuotientKeepsItsCurrencyAndRecurringExactBasis() throws {
        let value = try MoneyCalculations.quotient(Money("10", currency: .eur), by: ExactDecimal("3"))
        #expect(value.unit == .money(.eur))
        #expect(value.value == (try ExactRational(numerator: ExactDecimal("10"), denominator: ExactDecimal("3"))))
        #expect(throws: DomainValidationError.self) {
            try MoneyCalculations.quotient(Money("10", currency: .eur), by: .zero)
        }
    }

    @Test func conversionUsesTheAcceptedDirectionWithoutEarlyRounding() throws {
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd),
            rate: ExactDecimal("1.005"),
            provenance: RateProvenance(source: "User", date: FinancialDate(year: 2026, month: 10, day: 4)))
        let result = try MoneyCalculations.convert(Money("2", currency: .eur), using: rate)
        #expect(result.unit == .money(.usd))
        #expect(result.value == ExactRational(try ExactDecimal("2.01")))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try MoneyCalculations.convert(Money("2", currency: .usd), using: rate)
        }
    }

    @Test func moneyOutputRequiresAnExplicitPolicyAndMoneyUnit() throws {
        let quotient = try MoneyCalculations.quotient(Money("10", currency: .eur), by: ExactDecimal("3"))
        let policy = try DecimalQuantization(scale: 2)
        let result = try MoneyCalculations.quantize(quotient, using: policy)
        #expect(result.money == (try Money("3.33", currency: .eur)))
        #expect(result.quantization.basis == quotient.value)
        #expect(result.quantization.policy == policy)
        #expect(result.quantization.wasRounded)
        #expect(throws: DomainValidationError.self) {
            try MoneyCalculations.quantize(ExactQuantity(value: .one, unit: .scalar), using: policy)
        }
    }

    @Test func conversionDefaultsToTargetPrecisionAndRetainsItsRate() throws {
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd),
            rate: ExactDecimal("1.005"),
            provenance: RateProvenance(source: "User", date: FinancialDate(year: 2026, month: 10, day: 4)))
        let result = try MoneyCalculations.converted(Money("2", currency: .eur), using: rate)
        #expect(result.money == (try Money("2.01", currency: .usd)))
        #expect(result.quantization.policy == (try DecimalQuantization(scale: 2, rounding: .halfEven)))
        #expect(result.exchangeRate == rate)
        let explicit = try DecimalQuantization(scale: 0, rounding: .towardZero)
        let integer = try MoneyCalculations.quantize(
            MoneyCalculations.convert(Money("2", currency: .eur), using: rate), using: explicit)
        #expect(integer.money == (try Money("2", currency: .usd)))
        #expect(integer.quantization.policy == explicit)
        #expect(result.quantization.policy.rounding == .halfEven)
    }
    @Test func defaultPrecisionUsesTheTargetCatalogAndSignedHalfEven() throws {
        let yen = try Currency(code: "JPY", minorUnits: 0)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: yen), rate: ExactDecimal("1.5"),
            provenance: RateProvenance(source: "User", date: FinancialDate(year: 2026, month: 10, day: 4)))
        for (amount, expected) in [("1", "2"), ("-1", "-2"), ("3", "4"), ("-3", "-4")] {
            let result = try MoneyCalculations.converted(Money(amount, currency: .eur), using: rate)
            #expect(result.money == (try Money(expected, currency: yen)))
            #expect(result.quantization.policy.scale == 0)
            #expect(result.quantization.wasRounded)
        }
    }
    @Test func threeDigitCurrencyConvertsAtItsOwnPrecision() throws {
        let kuwaiti = try Currency(code: "KWD")
        #expect(kuwaiti.minorUnits == 3)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: kuwaiti), rate: ExactDecimal("0.0005"),
            provenance: RateProvenance(source: "User", date: FinancialDate(year: 2026, month: 10, day: 4)))
        // Amount x 0.0005 is a tie at the third digit for odd amounts; half-even keeps an even last digit.
        let cases = [("1", "0"), ("3", "0.002"), ("5", "0.002"), ("7", "0.004"), ("-5", "-0.002"), ("2000", "1")]
        for (amount, expected) in cases {
            let result = try MoneyCalculations.converted(Money(amount, currency: .eur), using: rate)
            #expect(result.money == (try Money(expected, currency: kuwaiti)))
            #expect(result.quantization.policy.scale == 3)
        }
        let exact = try MoneyCalculations.converted(Money("10", currency: .eur), using: rate)
        #expect(exact.money == (try Money("0.005", currency: kuwaiti)))
        #expect(!exact.quantization.wasRounded)
    }
}
