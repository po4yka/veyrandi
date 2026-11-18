import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// A holding with no amount states why, so Capital offers the action that closes the gap.
struct NativeCapitalPositionGapTests {
    private func position(
        _ fixture: NativeLedgerFixture, _ book: LedgerBook, valuedAfter seconds: TimeInterval
    ) throws -> NativeOverviewPosition {
        let capital = try NativeOverviewProjection.calculate(
            read: fixture.read(book),
            query: .init(
                period: .init(start: .init(year: 2026, month: 9, day: 1), end: .init(year: 2026, month: 9, day: 30)),
                today: fixture.day, firstWeekday: 2, reportingCurrency: .eur, rates: [],
                valuationInstant: fixture.instant.addingTimeInterval(seconds),
                timeZone: TimeZone(identifier: "UTC") ?? .gmt)
        ).capital
        let id = book.capital.holdings[0].position.id
        return try #require((capital.assets + capital.liabilities).first { $0.holdingID == id })
    }

    private func priced(
        _ fixture: NativeLedgerFixture, _ price: Money, after seconds: TimeInterval
    ) throws -> LedgerBook {
        let read = try InvestmentTradeFixture.read(fixture)
        var input = try NativeInvestmentPriceInput(source: read.ledger.capital.assets[0], cutoff: fixture.day)
        input.date = fixture.day; input.currency = price.currency
        let instant = fixture.instant.addingTimeInterval(seconds)
        let prepared = try NativeInvestmentPricePreparation.prepare(
            input, price: price, read: read, deviceID: fixture.device, at: instant)
        return try read.ledger.applying(prepared.command, at: instant).book
    }

    @Test func aHoldingWithNoPriceNeedsAPrice() throws {
        let fixture = try NativeLedgerFixture()
        let book = try InvestmentTradeFixture.read(fixture).ledger
        let row = try position(fixture, book, valuedAfter: 0)
        #expect(row.amount == nil)
        #expect(row.gap == .price)
    }

    @Test func aPricedHoldingWithNoRateNeedsARateNotAPrice() throws {
        let fixture = try NativeLedgerFixture()
        let book = try priced(fixture, Money("20", currency: .usd), after: 0)
        let row = try position(fixture, book, valuedAfter: 60)
        #expect(row.amount == nil)
        #expect(row.gap == .rate)
    }

    /// The valuation instant of an open screen: a price observed after it does not count until the instant moves.
    @Test func aPriceObservedAfterTheValuationInstantDoesNotCount() throws {
        let fixture = try NativeLedgerFixture()
        let book = try priced(fixture, Money("20", currency: .eur), after: 60)
        let stale = try position(fixture, book, valuedAfter: 0)
        #expect(stale.amount == nil)
        #expect(stale.gap == .price)
        let fresh = try position(fixture, book, valuedAfter: 60)
        #expect(fresh.amount != nil)
        #expect(fresh.gap == nil)
    }
}
