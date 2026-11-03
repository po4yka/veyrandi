import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeCurrencyConverterTests {
    private let today: FinancialDate

    init() throws { today = try FinancialDate(year: 2026, month: 11, day: 3) }

    private func rate(
        _ source: Currency, _ destination: Currency, _ value: String, daysAgo: Int = 0
    ) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: .init(source: source, destination: destination), rate: ExactDecimal(value),
            provenance: .init(source: "Manual", date: today.adding(days: -daysAgo), manualOverride: true))
    }

    @Test func directRateUsesTheNewestFactAndReportsAge() throws {
        let rates = [try rate(.eur, .usd, "1.10", daysAgo: 9), try rate(.eur, .usd, "1.20", daysAgo: 6)]
        let result = try #require(
            try NativeCurrencyConverter.convert(Money("10", currency: .eur), to: .usd, rates: rates, today: today))
        #expect(result.converted == Money(try ExactDecimal("12"), currency: .usd))
        #expect(result.ageDays == 6)
        #expect((result.ageDays ?? 0) > NativeCurrencyConverter.freshDays)
    }

    @Test func inverseRateDividesAndRoundsHalfEvenToMinorUnits() throws {
        let rates = [try rate(.usd, .eur, "3")]
        let result = try #require(
            try NativeCurrencyConverter.convert(Money("1", currency: .eur), to: .usd, rates: rates, today: today))
        #expect(result.converted == Money(try ExactDecimal("0.33"), currency: .usd))
        guard case .inverse = result.route else { Issue.record("expected inverse"); return }
    }

    @Test func crossRateGoesThroughOneSharedCurrency() throws {
        let gel = try Currency(code: "GEL")
        let rates = [try rate(.eur, .usd, "1.2", daysAgo: 1), try rate(gel, .usd, "0.4", daysAgo: 2)]
        let result = try #require(
            try NativeCurrencyConverter.convert(Money("10", currency: .eur), to: gel, rates: rates, today: today))
        #expect(result.converted == Money(try ExactDecimal("30"), currency: gel))
        #expect(result.ageDays == 2)
        guard case .cross(let via, _, _, _, _) = result.route else { Issue.record("expected cross"); return }
        #expect(via == .usd)
    }

    @Test func futureRatesAreIgnoredAndSameDayRatesDoNotDependOnOrder() throws {
        let future = try rate(.eur, .usd, "9", daysAgo: -1)
        #expect(
            try NativeCurrencyConverter.convert(Money("1", currency: .eur), to: .usd, rates: [future], today: today)
                == nil)
        let first = try rate(.eur, .usd, "1.1"), second = try rate(.eur, .usd, "1.2")
        let forward = try NativeCurrencyConverter.convert(
            Money("10", currency: .eur), to: .usd, rates: [first, second], today: today)
        let backward = try NativeCurrencyConverter.convert(
            Money("10", currency: .eur), to: .usd, rates: [second, first], today: today)
        #expect(forward?.converted == backward?.converted)
    }

    @Test func missingRateIsUnavailableAndEnteredRateIsExplicit() throws {
        #expect(
            try NativeCurrencyConverter.convert(Money("5", currency: .eur), to: .usd, rates: [], today: today) == nil)
        let entered = try NativeCurrencyConverter.convert(
            Money("5", currency: .eur), to: .usd, enteredRate: ExactDecimal("1.5"))
        #expect(entered.converted == Money(try ExactDecimal("7.5"), currency: .usd))
        #expect(entered.ageDays == nil)
        #expect(throws: DomainValidationError.self) {
            try NativeCurrencyConverter.convert(Money("5", currency: .eur), to: .usd, enteredRate: .zero)
        }
    }
}

struct NativeCurrencyConverterRouteTests {
    private let today: FinancialDate

    init() throws { today = try FinancialDate(year: 2026, month: 11, day: 3) }

    private func rate(
        _ source: Currency, _ destination: Currency, _ value: String, daysAgo: Int
    ) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: .init(source: source, destination: destination), rate: ExactDecimal(value),
            provenance: .init(source: "Manual", date: today.adding(days: -daysAgo), manualOverride: true))
    }

    @Test func aNewerReverseRateBeatsAnOlderPairRate() throws {
        let rates = [try rate(.eur, .usd, "1.10", daysAgo: 300), try rate(.usd, .eur, "0.8", daysAgo: 0)]
        let result = try #require(
            try NativeCurrencyConverter.convert(Money("8", currency: .eur), to: .usd, rates: rates, today: today))
        #expect(result.converted == Money(try ExactDecimal("10"), currency: .usd))
        #expect(result.ageDays == 0)
        #expect(result.isManual)
    }

    @Test func crossRateUsesTheFreshestThirdCurrency() throws {
        let gel = try Currency(code: "GEL")
        let rub = try Currency(code: "RUB")
        let rates = [
            try rate(.eur, .usd, "1.1", daysAgo: 90), try rate(.usd, gel, "2.7", daysAgo: 90),
            try rate(.eur, rub, "100", daysAgo: 1), try rate(rub, gel, "0.03", daysAgo: 2),
        ]
        let result = try #require(
            try NativeCurrencyConverter.convert(Money("10", currency: .eur), to: gel, rates: rates, today: today))
        guard case .cross(let via, _, _, _, _) = result.route else { Issue.record("expected cross"); return }
        #expect(via == rub)
        #expect(result.converted == Money(try ExactDecimal("30"), currency: gel))
    }
}
