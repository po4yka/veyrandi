import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// Every manual price stays in history, and the person chooses the one that values the holding.
struct NativeQuoteSelectionTests {
    /// The fixture holding with two manual prices of 20 and 25; the later one is selected.
    private func priced(_ fixture: NativeLedgerFixture) throws -> LedgerBook {
        var read = try InvestmentTradeFixture.read(fixture)
        for (price, seconds) in [("20", 0.0), ("25", 60.0)] {
            var input = try NativeInvestmentPriceInput(source: read.ledger.capital.assets[0], cutoff: fixture.day)
            input.date = fixture.day; input.currency = .eur
            let prepared = try NativeInvestmentPricePreparation.prepare(
                input, price: Money(price, currency: .eur), read: read, deviceID: fixture.device,
                at: fixture.instant.addingTimeInterval(seconds))
            read = try fixture.read(
                read.ledger.applying(prepared.command, at: fixture.instant.addingTimeInterval(seconds)).book)
        }
        return read.ledger
    }

    private func value(_ fixture: NativeLedgerFixture, _ book: LedgerBook) throws -> Money? {
        let capital = try NativeOverviewProjection.calculate(
            read: fixture.read(book),
            query: .init(
                period: .init(start: .init(year: 2026, month: 9, day: 1), end: .init(year: 2026, month: 9, day: 30)),
                today: fixture.day, firstWeekday: 2, reportingCurrency: .eur, rates: [],
                valuationInstant: fixture.instant.addingTimeInterval(120),
                timeZone: TimeZone(identifier: "UTC") ?? .gmt)
        ).capital
        return capital.assets.first { $0.holdingID == book.capital.holdings[0].position.id }?.amount
    }

    @Test func choosingAnEarlierPriceValuesTheHoldingAndKeepsEveryPrice() throws {
        let fixture = try NativeLedgerFixture()
        let book = try priced(fixture)
        let asset = book.capital.assets[0]
        #expect(asset.quotes.count == 2)
        // Half of 10 shares at the selected 25.
        let before = try value(fixture, book)
        let selectedValue = try Money("125", currency: .eur)
        #expect(before == selectedValue)
        let earlier = try #require(asset.quotes.first { $0.basis.unitPrice == (try Money("20", currency: .eur)) })
        let prepared = try NativeQuoteSelectionPreparation.prepare(
            asset: asset.asset.id, quote: earlier.id, read: fixture.read(book), deviceID: fixture.device,
            operationID: UUID(), at: fixture.instant.addingTimeInterval(120))
        let chosen = try book.applying(prepared.command, at: fixture.instant.addingTimeInterval(120)).book
        #expect(chosen.capital.assets[0].selectedQuote?.id == earlier.id)
        #expect(chosen.capital.assets[0].quotes.count == 2)
        let after = try value(fixture, chosen)
        let earlierValue = try Money("100", currency: .eur)
        #expect(after == earlierValue)
        #expect(try chosen.balances(asOf: fixture.day) == book.balances(asOf: fixture.day))
        #expect(try LedgerArchive.decode(LedgerArchive.encode(chosen), spaceID: fixture.space) == chosen)
    }

    @Test func theSelectedPriceOrAMissingPriceIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let book = try priced(fixture)
        let asset = book.capital.assets[0]
        let selected = try #require(asset.selectedQuote)
        #expect(throws: DomainValidationError.self) {
            try NativeQuoteSelectionPreparation.prepare(
                asset: asset.asset.id, quote: selected.id, read: fixture.read(book), deviceID: fixture.device,
                operationID: UUID(), at: fixture.instant.addingTimeInterval(120))
        }
        #expect(throws: DomainValidationError.self) {
            try NativeQuoteSelectionPreparation.prepare(
                asset: asset.asset.id, quote: EntityID(), read: fixture.read(book), deviceID: fixture.device,
                operationID: UUID(), at: fixture.instant.addingTimeInterval(120))
        }
    }
}
