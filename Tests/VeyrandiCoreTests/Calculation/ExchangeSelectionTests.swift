import Foundation
import Testing
import VeyrandiCore

struct ExchangeSelectionTests {
    private let asOf: FinancialDate

    init() throws { asOf = try Self.date(10, 4) }

    private static func date(_ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: month, day: day)
    }

    private func id(_ number: Int) throws -> EntityID<ExchangeRateBasis> {
        let text = "00000000-0000-0000-0000-" + String(format: "%012d", number)
        return EntityID(try #require(UUID(uuidString: text)))
    }

    private func rate(
        _ source: Currency, _ destination: Currency, _ value: String, on day: FinancialDate,
        origin: String = "ECB", manual: Bool = false, number: Int = 0
    ) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            id: number == 0 ? EntityID() : id(number), pair: CurrencyPair(source: source, destination: destination),
            rate: ExactDecimal(value), provenance: RateProvenance(source: origin, date: day, manualOverride: manual))
    }

    private let usdToEur = CurrencyPair(source: .usd, destination: .eur)

    @Test func ageExactlyAtTheLimitIsEligibleAndOneDayOlderIsNot() throws {
        let policy = try ExchangeSelectionPolicy(maximumAgeDays: 3)
        let atLimit = try rate(.usd, .eur, "0.9", on: try Self.date(10, 1))
        let tooOld = try rate(.usd, .eur, "0.9", on: try Self.date(9, 30))
        let selected = try ExchangeSelection.select(pair: usdToEur, asOf: asOf, rates: [atLimit], policy: policy)
        #expect(selected?.observation == atLimit)
        #expect(try ExchangeSelection.select(pair: usdToEur, asOf: asOf, rates: [tooOld], policy: policy) == nil)
    }

    @Test func aFutureDatedObservationIsRejected() throws {
        let future = try rate(.usd, .eur, "0.9", on: try Self.date(10, 5))
        #expect(try ExchangeSelection.select(pair: usdToEur, asOf: asOf, rates: [future]) == nil)
    }

    @Test func aManualOverrideBeatsAnAutomaticQuoteOfTheSameDayOnlyWhenManualPreferenceIsOn() throws {
        let manual = try rate(.usd, .eur, "0.8", on: try Self.date(10, 4), origin: "Manual", manual: true)
        let automatic = try rate(.usd, .eur, "0.9", on: try Self.date(10, 4))
        let selected = try ExchangeSelection.select(pair: usdToEur, asOf: asOf, rates: [automatic, manual])
        #expect(selected?.observation == manual)
        // Without the preference, two unequal quotes of one day and orientation are a conflict.
        #expect(throws: DomainValidationError.conflict) {
            try ExchangeSelection.select(
                pair: usdToEur, asOf: asOf, rates: [automatic, manual],
                policy: try ExchangeSelectionPolicy(preferManual: false))
        }
    }

    @Test func aNewerAutomaticQuoteBeatsAnOlderManualOverride() throws {
        let manual = try rate(.usd, .eur, "0.8", on: try Self.date(9, 1), origin: "Manual", manual: true)
        let automatic = try rate(.usd, .eur, "0.9", on: try Self.date(10, 4))
        let selected = try ExchangeSelection.select(pair: usdToEur, asOf: asOf, rates: [manual, automatic])
        #expect(selected?.observation == automatic)
    }

    @Test func equalQuotesSelectTheLowerObservationID() throws {
        let low = try rate(.usd, .eur, "0.9", on: try Self.date(10, 4), number: 1)
        let high = try rate(.usd, .eur, "0.9", on: try Self.date(10, 4), number: 2)
        for rates in [[low, high], [high, low]] {
            #expect(try ExchangeSelection.select(pair: usdToEur, asOf: asOf, rates: rates)?.observation == low)
        }
    }

    @Test func inverseSelectionUsesTheExactReciprocal() throws {
        let quote = try rate(.usd, .eur, "3", on: try Self.date(10, 4))
        let selected = try #require(
            try ExchangeSelection.select(
                pair: CurrencyPair(source: .eur, destination: .usd), asOf: asOf, rates: [quote]))
        #expect(selected.inverted)
        let three = ExactRational(try ExactDecimal("3"))
        #expect(try selected.multiplier.multiplied(by: three) == .one)
    }

    @Test func unequalQuotesOfOneOrientationOnOneDateConflict() throws {
        let first = try rate(.usd, .eur, "0.8", on: try Self.date(10, 4))
        let second = try rate(.usd, .eur, "0.9", on: try Self.date(10, 4))
        #expect(throws: DomainValidationError.conflict) {
            try ExchangeSelection.select(pair: usdToEur, asOf: asOf, rates: [first, second])
        }
    }

    @Test func aPairBuiltFromCurrencyCodesSelectsForCatalogMoney() throws {
        let usd = try Currency(code: "USD")
        let eur = try Currency(code: "EUR")
        let quote = try rate(usd, eur, "0.9", on: try Self.date(10, 4))
        let selected = try ExchangeSelection.select(pair: usdToEur, asOf: asOf, rates: [quote])
        #expect(selected?.observation == quote)
        #expect(selected?.inverted == false)
        let reverse = try ExchangeSelection.select(
            pair: CurrencyPair(source: .eur, destination: .usd), asOf: asOf, rates: [quote])
        #expect(reverse?.inverted == true)
        // A precision that differs from the catalog cannot be built, so one code never has two precisions.
        #expect(throws: (any Error).self) { try Currency(code: "EUR", minorUnits: 3) }
    }

    @Test func theAllowedSourceFiltersEveryObservationIncludingManualOverrides() throws {
        let policy = try ExchangeSelectionPolicy(allowedSource: "ECB")
        let manualOther = try rate(.usd, .eur, "0.8", on: asOf, origin: "Manual", manual: true)
        let automatic = try rate(.usd, .eur, "0.9", on: try Self.date(10, 3))
        let manualAllowed = try rate(.usd, .eur, "0.7", on: try Self.date(10, 3), origin: "ECB", manual: true)
        #expect(
            try ExchangeSelection.select(pair: usdToEur, asOf: asOf, rates: [manualOther], policy: policy) == nil)
        #expect(
            try ExchangeSelection.select(pair: usdToEur, asOf: asOf, rates: [manualOther, automatic], policy: policy)?
                .observation == automatic)
        #expect(
            try ExchangeSelection.select(
                pair: usdToEur, asOf: asOf, rates: [manualOther, automatic, manualAllowed], policy: policy)?
                .observation == manualAllowed)
    }

    @Test func aDirectQuoteBeatsAnInvertedQuoteOfTheSameDate() throws {
        let direct = try rate(.eur, .usd, "1.10", on: asOf)
        let inverse = try rate(.usd, .eur, "0.9091", on: asOf)
        let eurToUsd = CurrencyPair(source: .eur, destination: .usd)
        for rates in [[direct, inverse], [inverse, direct]] {
            let selected = try #require(try ExchangeSelection.select(pair: eurToUsd, asOf: asOf, rates: rates))
            #expect(selected.observation == direct)
            #expect(!selected.inverted)
            #expect(selected.multiplier == ExactRational(try ExactDecimal("1.10")))
        }
    }

    @Test func aNewerInvertedQuoteBeatsAnOlderDirectQuote() throws {
        let olderDirect = try rate(.eur, .usd, "1.10", on: try Self.date(10, 3))
        let newerInverse = try rate(.usd, .eur, "0.8", on: asOf)
        let selected = try #require(
            try ExchangeSelection.select(
                pair: CurrencyPair(source: .eur, destination: .usd), asOf: asOf, rates: [olderDirect, newerInverse]))
        #expect(selected.observation == newerInverse)
        #expect(selected.inverted)
    }

    @Test func unequalInvertedQuotesOnOneDateStillConflict() throws {
        let first = try rate(.usd, .eur, "0.8", on: asOf)
        let second = try rate(.usd, .eur, "0.9", on: asOf)
        #expect(throws: DomainValidationError.conflict) {
            try ExchangeSelection.select(
                pair: CurrencyPair(source: .eur, destination: .usd), asOf: asOf, rates: [first, second])
        }
    }

    @Test func aSameDayRoundedReciprocalDoesNotConflictWithTheDirectQuote() throws {
        let direct = try rate(.usd, .eur, "0.92", on: asOf)
        let inverse = try rate(.eur, .usd, "1.087", on: asOf)
        let selected = try #require(try ExchangeSelection.select(pair: usdToEur, asOf: asOf, rates: [inverse, direct]))
        #expect(selected.observation == direct)
        #expect(selected.multiplier == ExactRational(try ExactDecimal("0.92")))
    }

    @Test func directQuotesOfOneSourceAndDateStillConflictWhenTheyDiffer() throws {
        let morning = try ExchangeRateBasis(
            id: EntityID(), pair: usdToEur, rate: ExactDecimal("0.92"),
            provenance: RateProvenance(source: "ECB", date: asOf, observedAt: Date(timeIntervalSince1970: 1_000)))
        let evening = try ExchangeRateBasis(
            id: EntityID(), pair: usdToEur, rate: ExactDecimal("0.93"),
            provenance: RateProvenance(source: "ECB", date: asOf, observedAt: Date(timeIntervalSince1970: 2_000)))
        #expect(throws: DomainValidationError.conflict) {
            try ExchangeSelection.select(pair: usdToEur, asOf: asOf, rates: [morning, evening])
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func manyRatesConvertEveryAmountWithTheLatestAcceptedRateOfItsPair() throws {
        let codes = ["USD", "EUR", "RUB", "GEL", "GBP", "JPY", "CHF", "AUD", "CAD", "SEK", "NOK"]
        let currencies = try codes.map { try Currency(code: $0) }
        // One orientation per currency pair: opposite quotes of one pair are a separate rule.
        let pairs = currencies.enumerated().flatMap { index, source in
            currencies[(index + 1)...].map { CurrencyPair(source: source, destination: $0) }
        }.prefix(50)
        var rates: [ExchangeRateBasis] = []
        for (index, pair) in pairs.enumerated() {
            for offset in 0..<100 {
                let day = try Self.date(1 + offset / 28, 1 + offset % 28)
                rates.append(
                    try rate(
                        pair.source, pair.destination, String((index + 1) * 1000 + offset), on: day))
            }
        }
        #expect(rates.count == 5000)
        let fixture = try CalculationFixture()
        let context = try FinancialCalculationContext(
            basis: fixture.readBasis, cutoff: fixture.day, reportingCurrency: .eur, rates: rates)
        var converted = 0
        for (index, pair) in pairs.enumerated() {
            for amount in 1...100 {
                let money = try Money(String(amount), currency: pair.source)
                let result = try #require(try context.converted(money, to: pair.destination))
                let expected = Int64(amount * ((index + 1) * 1000 + 99))
                #expect(
                    result
                        == ExactQuantity(
                            value: ExactRational(ExactDecimal(integer: expected)), unit: .money(pair.destination)))
                converted += 1
            }
        }
        #expect(converted == 5000)
    }
}
