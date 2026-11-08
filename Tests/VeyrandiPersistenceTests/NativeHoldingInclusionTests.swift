import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// A holding can leave net worth without losing its records, and later changes keep that choice.
struct NativeHoldingInclusionTests {
    private func capital(_ fixture: NativeLedgerFixture, _ book: LedgerBook) throws -> NativeOverviewCapital {
        try NativeOverviewProjection.calculate(
            read: fixture.read(book),
            query: .init(
                period: .init(start: .init(year: 2026, month: 9, day: 1), end: .init(year: 2026, month: 9, day: 30)),
                today: fixture.day, firstWeekday: 2, reportingCurrency: .eur, rates: [],
                valuationInstant: fixture.instant, timeZone: TimeZone(identifier: "UTC") ?? .gmt)
        ).capital
    }

    private func include(
        _ included: Bool, _ fixture: NativeLedgerFixture, _ book: LedgerBook, after seconds: TimeInterval = 0
    ) throws -> LedgerBook {
        let prepared = try NativeHoldingInclusionPreparation.prepare(
            position: book.capital.holdings[0].position.id, included: included, read: fixture.read(book),
            deviceID: fixture.device, operationID: UUID(), at: fixture.instant.addingTimeInterval(seconds))
        return try book.applying(prepared.command, at: fixture.instant.addingTimeInterval(seconds)).book
    }

    @Test func anExcludedHoldingLeavesNetWorthAndKeepsTheChoiceAfterATrade() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let id = read.ledger.capital.holdings[0].position.id
        let holdingRow = { (value: NativeOverviewCapital) in value.assets.contains { $0.holdingID == id } }
        #expect(holdingRow(try capital(fixture, read.ledger)))

        let excluded = try include(false, fixture, read.ledger)
        #expect(excluded.capital.holdings[0].position.includedInNetWorth == false)
        #expect(!holdingRow(try capital(fixture, excluded)))
        // Records and cash stay as entered.
        #expect(excluded.capital.holdings[0].records == read.ledger.capital.holdings[0].records)
        #expect(try excluded.balances(asOf: fixture.day) == read.ledger.balances(asOf: fixture.day))

        // A later trade and a corporate action keep the choice.
        let review = try InvestmentTradeFixture.review(
            fixture, read: fixture.read(excluded), side: .buy, quantity: "1", gross: "10", fee: "1")
        let traded = try excluded.applying(
            fixture.command(
                "trade", [.reviewedInvestmentTrade(review)],
                identity: .init(
                    payloadDigest: "trade",
                    expectedRevisions: [
                        .init(
                            target: .assetPosition(.init(spaceID: fixture.space, id: id)),
                            revision: review.source.position.metadata.revision)
                    ]), detailed: true),
            at: fixture.instant
        ).book
        #expect(traded.capital.holdings[0].position.includedInNetWorth == false)
        let split = try InvestmentActionFixture.prepare(
            fixture, read: fixture.read(excluded), kind: .split(numerator: .init("2"), denominator: .init("1")))
        let actioned = try excluded.applying(split.command, at: fixture.instant).book
        #expect(actioned.capital.holdings[0].position.includedInNetWorth == false)

        #expect(try LedgerArchive.decode(LedgerArchive.encode(traded), spaceID: fixture.space) == traded)
        let restored = try LedgerRestore.rebuild(traded, destination: SpaceID()).book
        #expect(restored.capital.holdings[0].position.includedInNetWorth == false)

        let again = try include(true, fixture, traded, after: 60)
        #expect(again.capital.holdings[0].position.includedInNetWorth)
        #expect(holdingRow(try capital(fixture, again)))
    }

    @Test func theSameChoiceOrAStaleReadIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        #expect(throws: DomainValidationError.self) { try include(true, fixture, read.ledger) }
        let stale = try NativeHoldingInclusionPreparation.prepare(
            position: read.ledger.capital.holdings[0].position.id, included: false, read: read,
            deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let excluded = try include(false, fixture, read.ledger)
        // A command prepared on the earlier read names an older revision of the position.
        #expect(throws: (any Error).self) { try excluded.applying(stale.command, at: fixture.instant) }
    }
}
