import Foundation
import Testing
import VeyrandiCore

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
        #expect(throws: DomainValidationError.invalidValue("same currency conversion")) {
            try ExchangeRateBasis.manual(pair: .init(source: .usd, destination: .usd), rate: .one, date: day)
        }
        #expect(throws: DomainValidationError.invalidValue("rate observation time")) {
            try ExchangeRateBasis.manual(
                pair: .init(source: .usd, destination: .eur), rate: .one, date: day,
                observedAt: Date(timeIntervalSince1970: .infinity))
        }
    }
}

extension ManualExchangeRateTests {
    @Test("One exchange basis ID cannot carry two different rates across events")
    func basisIDIsUniqueByValue() throws {
        let fixture = try LedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 4)
        let unit = try AccountUnit(metadata: fixture.metadata, account: fixture.unit.account, currency: .usd)
        let account = try Account(
            id: fixture.unit.account.id, metadata: fixture.metadata, name: "Synthetic", type: .bank)
        let provenance = try RateProvenance(source: "Synthetic accepted rate", date: day)
        let id = EntityID<ExchangeRateBasis>()
        let basis = try ExchangeRateBasis(
            id: id, pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.10"), provenance: provenance)
        let other = try ExchangeRateBasis(
            id: id, pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.20"), provenance: provenance)
        func book(_ bases: [ExchangeRateBasis]) throws -> LedgerBook {
            try LedgerBook(
                spaceID: fixture.metadata.spaceID, accounts: [account], units: [unit],
                events: bases.map { try convertedExpense(fixture, unit: unit, basis: $0, day: day) })
        }
        #expect(throws: DomainValidationError.duplicateIdentity) { try book([basis, other]) }
        #expect(try book([basis, basis]).events.count == 2)
    }

    private func convertedExpense(
        _ fixture: LedgerFixture, unit: AccountUnit, basis: ExchangeRateBasis, day: FinancialDate
    ) throws -> LedgerEvent {
        let amount = try Money("10", currency: .eur)
        let component = try EventComponent(metadata: fixture.metadata, purpose: .expense, amount: amount)
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.metadata.spaceID, id: component.id),
            unit: unit, amount: MoneyCalculations.converted(amount, using: basis).money.negated())
        return try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(
                components: [component], movements: [movement], annotations: .init(conversionRates: [basis])))
    }
}

extension ManualExchangeRateTests {
    @Test("A conversion rate may not be dated after the financial date of its event")
    func rateDateAgainstFinancialDate() throws {
        let fixture = try LedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 4)
        let unit = try AccountUnit(metadata: fixture.metadata, account: fixture.unit.account, currency: .usd)
        func event(rateDate: FinancialDate) throws -> LedgerEvent {
            let basis = try ExchangeRateBasis(
                pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.10"),
                provenance: RateProvenance(source: "Synthetic accepted rate", date: rateDate))
            return try convertedExpense(fixture, unit: unit, basis: basis, day: day)
        }
        #expect(throws: DomainValidationError.invalidValue("conversion rate date")) {
            try event(rateDate: day.adding(days: 1))
        }
        #expect(try event(rateDate: day).content.conversionRates.count == 1)
        #expect(try event(rateDate: day.adding(days: -1)).content.conversionRates.count == 1)
    }
}
