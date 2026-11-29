import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeRetainedCompanionTests {
    private func installed(_ fixture: NativeEntryFixture) throws -> FinancialEngineRead {
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(book)
        var input = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        input.currency = .eur
        input.name = "Companion shares"
        input.unitName = "shares"
        input.date = try fixture.day.adding(days: -1)
        let prepared = try NativeInvestmentPreparation.prepare(
            input,
            opening: .init(quantity: .init("3"), ownershipPercent: .init("50"), cost: Money("0.0001", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        return try fixture.read(book.applying(prepared.command, at: fixture.instant).book)
    }

    @Test func aRetainedOpeningRecoversThroughTheCompanionAndRefusesATrade() throws {
        let fixture = try NativeEntryFixture()
        let read = try installed(fixture)
        let original = read.ledger.capital.holdings[0]
        var input = NativeInvestmentOpeningCorrectionInput(
            source: original, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.account = .init(spaceID: fixture.space, id: fixture.source.id)
        let prepared = try NativeInvestmentOpeningPreparation.prepare(
            input,
            opening: .init(quantity: .init("12"), ownershipPercent: .init("50"), cost: Money("0.0001", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        let retained = try NativeReviewedLedgerCommand(
            command: prepared.command, source: read, preparedAt: fixture.instant)
        let expected = try NativeInvestmentRetainedPreparation.opening(retained, read: read)
        #expect(NativeInvestmentRetainedPreparation.openingIfAvailable(retained, read: read) == expected)
        #expect(NativeInvestmentRetainedPreparation.tradeIfAvailable(retained, read: read) == nil)
    }

    @Test func aRetainedTradeRecoversThroughTheCompanionAndRefusesAnOpening() throws {
        let fixture = try NativeEntryFixture()
        let read = try installed(fixture)
        var input = NativeInvestmentTradeInput(
            source: read.ledger.capital.holdings[0], side: .buy, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let prepared = try NativeInvestmentTradePreparation.prepare(
            input,
            amounts: .init(quantity: .init("1"), gross: Money("1", currency: .eur), fees: Money("0", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        let retained = try NativeReviewedLedgerCommand(
            command: prepared.command, source: read, preparedAt: fixture.instant)
        let expected = try NativeInvestmentRetainedPreparation.trade(retained, read: read)
        #expect(NativeInvestmentRetainedPreparation.tradeIfAvailable(retained, read: read) == expected)
        #expect(NativeInvestmentRetainedPreparation.openingIfAvailable(retained, read: read) == nil)
        #expect(NativeInvestmentReversalPreparation.retainedIfAvailable(retained, read: read) == nil)
        #expect(NativeInvestmentActionPreparation.retainedIfAvailable(retained, read: read) == nil)
        #expect(NativeActionReversalPreparation.retainedIfAvailable(retained, read: read) == nil)
    }
}
