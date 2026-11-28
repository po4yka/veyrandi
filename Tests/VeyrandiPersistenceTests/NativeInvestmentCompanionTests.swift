import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeInvestmentCompanionTests {
    @Test func aRetainedTradeReversalRecoversThroughTheCompanion() throws {
        let fixture = try NativeLedgerFixture()
        let (read, trades) = try InvestmentReversalFixture.traded(fixture, [.buy("5", "60", "2")])
        let prepared = try InvestmentReversalFixture.prepare(fixture, read: read, trade: trades[0])
        let retained = try NativeReviewedLedgerCommand(
            command: prepared.command, source: read, preparedAt: prepared.preparedAt)
        #expect(NativeInvestmentReversalPreparation.retainedIfAvailable(retained, read: read) == prepared)
        #expect(NativeInvestmentActionPreparation.retainedIfAvailable(retained, read: read) == nil)
        #expect(NativeActionReversalPreparation.retainedIfAvailable(retained, read: read) == nil)
    }

    @Test func aRetainedActionRecoversThroughTheCompanion() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let prepared = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .correction(quantity: .init("3"), addedCost: nil), reason: "Statement")
        let retained = try NativeReviewedLedgerCommand(
            command: prepared.command, source: read, preparedAt: fixture.instant)
        let expected = try NativeInvestmentActionPreparation.retained(retained, read: read)
        let companion = try #require(NativeInvestmentActionPreparation.retainedIfAvailable(retained, read: read))
        #expect(companion.command == expected.command)
        #expect(companion.quantityAfter == expected.quantityAfter)
        let book = try read.ledger.applying(prepared.command, at: fixture.instant).book
        let changed = try fixture.read(book)
        #expect(NativeInvestmentActionPreparation.retainedIfAvailable(retained, read: changed) == nil)
    }

    @Test func aRetainedActionReversalRecoversThroughTheCompanion() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let distribution = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .distribution(amount: Money("12.50", currency: .eur), unit: unit))
        let book = try read.ledger.applying(distribution.command, at: fixture.instant).book
        let source = try fixture.read(book)
        let prepared = try NativeActionReversalPreparation.prepare(
            position: book.capital.holdings[0].position.id, action: distribution.review.action.id,
            reason: "Statement", read: source, deviceID: fixture.device, operationID: UUID(), at: fixture.instant,
            cutoff: fixture.day, timeZoneIdentifier: "UTC")
        let retained = try NativeReviewedLedgerCommand(
            command: prepared.command, source: source, preparedAt: fixture.instant)
        let expected = try NativeActionReversalPreparation.retained(retained, read: source)
        let companion = try #require(NativeActionReversalPreparation.retainedIfAvailable(retained, read: source))
        #expect(companion.command == expected.command)
        #expect(companion.quantityAfter == expected.quantityAfter)
        let reversed = try book.applying(prepared.command, at: fixture.instant).book
        let changed = try fixture.read(reversed)
        #expect(NativeActionReversalPreparation.retainedIfAvailable(retained, read: changed) == nil)
    }
}
