import CostOfLifeCore
import Foundation
import Testing

@Suite("Manual exchange rates")
struct ManualExchangeRateTests {
    @Test("Manual evidence retains the exact rate, direction, date, and observation time")
    func manualEvidence() throws {
        let day = try FinancialDate(year: 2027, month: 1, day: 2)
        let observation = Date(timeIntervalSince1970: 100)
        let pair = CurrencyPair(source: .usd, destination: .gel)
        let basis = try ExchangeRateBasis.manual(
            pair: pair, rate: "2.7123456789012345678901234567890123456", date: day, observedAt: observation)
        #expect(basis.pair == pair)
        #expect(basis.rate == (try ExactDecimal("2.7123456789012345678901234567890123456")))
        #expect(basis.provenance.manualOverride)
        #expect(basis.provenance.source == "Manual")
        #expect(basis.provenance.date == day)
        #expect(basis.provenance.observedAt == observation)
    }
}

extension ManualExchangeRateTests {
    @Test("Manual rates work in both directions outside provider coverage")
    func supportedPairs() throws {
        let day = try FinancialDate(year: 1900, month: 1, day: 1)
        let currencies =
            [Currency.usd, .eur, .rub, .gel]
            + [
                try Currency(code: "CAD", minorUnits: 2), try Currency(code: "JPY", minorUnits: 0),
                try Currency(code: "KWD", minorUnits: 3), try Currency(code: "CHF", minorUnits: 2),
            ]
        for source in currencies {
            for destination in currencies where source != destination {
                let basis = try ExchangeRateBasis.manual(
                    pair: .init(source: source, destination: destination), rate: .one, date: day)
                #expect(basis.pair.source == source)
                #expect(basis.pair.destination == destination)
                #expect(basis.provenance.manualOverride)
                #expect(basis.provenance.observedAt == nil)
            }
        }
    }

    @Test(
        "Manual rate rejects invalid text and representability loss",
        arguments: [
            "0", "-0", "-1", "NaN", "Infinity", "1e2", "", " 1", "1,5", "1.2.3",
            "1.234567890123456789012345678901234567890123456789",
        ])
    func invalidRate(_ text: String) throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 4)
        #expect(throws: (any Error).self) {
            try ExchangeRateBasis.manual(pair: .init(source: .usd, destination: .rub), rate: text, date: day)
        }
    }

    @Test("Manual basis rejects identity pairs and nonfinite observation time")
    func invalidEvidence() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 4)
        let usdPrecision = try Currency(code: "USD", minorUnits: 3)
        for destination in [Currency.usd, usdPrecision] {
            #expect(throws: DomainValidationError.invalidValue("same currency conversion")) {
                try ExchangeRateBasis.manual(pair: .init(source: .usd, destination: destination), rate: .one, date: day)
            }
        }
        #expect(throws: DomainValidationError.invalidValue("rate observation time")) {
            try ExchangeRateBasis.manual(
                pair: .init(source: .usd, destination: .eur), rate: .one, date: day,
                observedAt: Date(timeIntervalSince1970: .infinity))
        }
    }
}
