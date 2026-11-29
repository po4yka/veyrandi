import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeConversionAvailabilityTests {
    private let huge = "99999999999999999999999999999999999999"

    private func day(_ day: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: 9, day: day) }

    private func rate(_ value: String, to destination: Currency) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: .init(source: .eur, destination: destination), rate: ExactDecimal(value),
            provenance: .init(source: "Manual entry", date: day(20), manualOverride: true))
    }

    @Test func savedRatesConvertAndTheSameCurrencyHasNoConversion() throws {
        let gel = try Currency(code: "GEL")
        let rates = [try rate("2.75", to: gel)]
        let converted = try #require(
            NativeCurrencyConverter.conversionIfAvailable(
                Money("100", currency: .eur), to: gel, rates: rates, today: day(24)))
        #expect(converted.converted == (try Money("275", currency: gel)))
        #expect(
            NativeCurrencyConverter.conversionIfAvailable(
                try Money("100", currency: .eur), to: .eur, rates: rates, today: try day(24)) == nil)
    }

    @Test func savedRatesAreNilWhenTheResultOverflows() throws {
        let gel = try Currency(code: "GEL")
        let converted = NativeCurrencyConverter.conversionIfAvailable(
            try Money(huge, currency: .eur), to: gel, rates: [try rate("2.75", to: gel)], today: try day(24))
        #expect(converted == nil)
    }

    @Test func enteredRatesConvertWhenPositive() throws {
        let conversion = try #require(
            NativeCurrencyConverter.conversionIfAvailable(
                Money("10", currency: .eur), to: .usd, enteredRate: ExactDecimal("1.5")))
        #expect(conversion.converted == (try Money("15", currency: .usd)))
        #expect(conversion.route == .entered(try ExactDecimal("1.5")))
    }

    @Test func enteredRatesAreNilForZeroOrTheSameCurrency() throws {
        let ten = try Money("10", currency: .eur)
        #expect(NativeCurrencyConverter.conversionIfAvailable(ten, to: .usd, enteredRate: .zero) == nil)
        #expect(NativeCurrencyConverter.conversionIfAvailable(ten, to: .eur, enteredRate: .one) == nil)
    }

    @Test func sixDigitRateTextRoundsTheRate() throws {
        let conversion = try NativeCurrencyConverter.convert(
            Money("10", currency: .eur), to: .usd, enteredRate: ExactDecimal("1.5"))
        #expect(conversion.sixDigitRateText == "1.5")
        let long = try NativeCurrencyConverter.convert(
            Money("10", currency: .eur), to: .usd, enteredRate: ExactDecimal("1.23456789"))
        #expect(long.sixDigitRateText == "1.234568")
    }

    @Test func sixDigitRateTextIsNilWhenTheRateOverflows() throws {
        let usd = Currency.usd
        let jpy = try Currency(code: "JPY")
        let first = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: usd), rate: ExactDecimal("9999999999999999999.9"),
            provenance: .init(source: "Manual entry", date: day(20), manualOverride: true))
        let second = try ExchangeRateBasis(
            pair: .init(source: usd, destination: jpy), rate: ExactDecimal("9999999999999999999.9"),
            provenance: .init(source: "Manual entry", date: day(20), manualOverride: true))
        let conversion = try #require(
            NativeCurrencyConverter.conversionIfAvailable(
                Money("0.01", currency: .eur), to: jpy, rates: [first, second], today: day(24)))
        #expect(conversion.sixDigitRateText == nil)
    }
}
