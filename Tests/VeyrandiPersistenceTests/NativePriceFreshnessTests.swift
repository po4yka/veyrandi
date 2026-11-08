import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// A manual price older than the freshness limit of its asset still values the holding and is marked stale,
/// with the same rule and default limit as a noncash valuation.
struct NativePriceFreshnessTests {
    private func priced(_ fixture: NativeLedgerFixture) throws -> LedgerBook {
        let read = try InvestmentTradeFixture.read(fixture)
        var input = try NativeInvestmentPriceInput(source: read.ledger.capital.assets[0], cutoff: fixture.day)
        input.date = fixture.day; input.currency = .eur
        let prepared = try NativeInvestmentPricePreparation.prepare(
            input, price: Money("25", currency: .eur), read: read, deviceID: fixture.device, at: fixture.instant)
        return try read.ledger.applying(prepared.command, at: fixture.instant).book
    }

    private func limit(
        _ days: Int, _ fixture: NativeLedgerFixture, _ book: LedgerBook
    ) throws -> NativeInvestmentMetadataPrepared {
        var input = NativeInvestmentMetadataInput(source: book.capital.assets[0])
        input.manualFreshnessDays = days
        return try NativeInvestmentMetadataPreparation.prepare(
            input, read: fixture.read(book), deviceID: fixture.device, at: fixture.instant.addingTimeInterval(60))
    }

    @Test func aManualPriceOlderThanTheLimitIsStaleAndStillValuesTheHolding() throws {
        let fixture = try NativeLedgerFixture()
        let book = try priced(fixture)
        let asset = book.capital.assets[0]
        let price = try #require(asset.quotes.last)
        #expect(asset.manualFreshnessDays == NoncashDefinition.defaultFreshnessDays)
        #expect(!asset.isStale(price, asOf: try fixture.day.adding(days: 365)))
        #expect(asset.isStale(price, asOf: try fixture.day.adding(days: 366)))

        let longer = try limit(500, fixture, book)
        let changed = try book.applying(longer.command, at: fixture.instant.addingTimeInterval(60)).book
        let kept = changed.capital.assets[0]
        #expect(kept.manualFreshnessDays == 500)
        #expect(!kept.isStale(price, asOf: try fixture.day.adding(days: 366)))
        #expect(kept.quotes == asset.quotes && kept.selectedQuote == asset.selectedQuote)

        // A later price keeps the limit, and the archive and a restore keep it too.
        var input = try NativeInvestmentPriceInput(source: kept, cutoff: fixture.day)
        input.date = fixture.day; input.currency = .eur
        let next = try NativeInvestmentPricePreparation.prepare(
            input, price: Money("30", currency: .eur), read: fixture.read(changed), deviceID: fixture.device,
            at: fixture.instant.addingTimeInterval(120))
        let repriced = try changed.applying(next.command, at: fixture.instant.addingTimeInterval(120)).book
        #expect(repriced.capital.assets[0].manualFreshnessDays == 500)
        #expect(try LedgerArchive.decode(LedgerArchive.encode(repriced), spaceID: fixture.space) == repriced)
        let restored = try LedgerRestore.rebuild(repriced, destination: SpaceID()).book
        #expect(restored.capital.assets[0].manualFreshnessDays == 500)
    }

    @Test func aLimitOutsideTheNoncashRangeIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let book = try priced(fixture)
        #expect(throws: DomainValidationError.self) { try limit(-1, fixture, book) }
        #expect(throws: DomainValidationError.self) { try limit(36_501, fixture, book) }
    }
}
