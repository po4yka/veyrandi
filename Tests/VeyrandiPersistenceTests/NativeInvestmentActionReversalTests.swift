import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// A reviewed reversal removes one corporate action with its lot, cost and cash, and keeps the action in history.
struct NativeInvestmentActionReversalTests {
    @Test func aSplitReversalRestoresTheQuantityAndKeepsTheActionInHistory() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let split = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .split(numerator: .init("2"), denominator: .init("1")))
        let book = try read.ledger.applying(split.command, at: fixture.instant).book
        let prepared = try reverse(split.review.action.id, in: book, fixture: fixture, reason: " Entered twice ")
        #expect(prepared.quantityBefore == (try ExactDecimal("20")))
        #expect(prepared.quantityAfter == (try ExactDecimal("10")))
        #expect(prepared.command.reason == "Entered twice")
        #expect(prepared.projection.balances == prepared.projection.beforeBalances)
        let reversed = try book.applying(prepared.command, at: fixture.instant).book
        let value = try InvestmentEngine.evaluate(
            reversed.capital.holdings[0], read: fixture.read(reversed), cutoff: fixture.day, at: fixture.instant)
        #expect(value.holding.value?.quantity == (try ExactDecimal("10")))
        #expect(value.holding.value?.currentBasis?.value == (try ExactRational(ExactDecimal("100"))))
        // The action stays in history without a financial effect.
        let action = try #require(reversed.capital.assets[0].actions.first)
        #expect(!action.metadata.state.hasFinancialEffect)
        let position = LedgerEntityReference.assetPosition(
            .init(spaceID: fixture.space, id: reversed.capital.holdings[0].position.id))
        #expect(reversed.revisions.last { $0.target == position }?.detailedChange?.reason == "Entered twice")
        #expect(try LedgerArchive.decode(LedgerArchive.encode(reversed), spaceID: fixture.space) == reversed)
        let restored = try LedgerRestore.rebuild(reversed, destination: SpaceID()).book
        #expect(restored.capital.assets[0].actions.map(\.metadata.state.hasFinancialEffect) == [false])
        // A second reversal of the same action is refused.
        #expect(throws: DomainValidationError.investmentActionUnavailable) {
            try reverse(split.review.action.id, in: reversed, fixture: fixture)
        }
    }

    @Test func aDistributionReversalMovesItsCashToTrashThatCannotReturnAlone() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let distribution = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .distribution(amount: Money("12.50", currency: .eur), unit: unit))
        let book = try read.ledger.applying(distribution.command, at: fixture.instant).book
        let account = fixture.sourceOpening.accountUnit
        #expect(try book.balance(for: account, asOf: fixture.day).basis == .anchored(Money("512.50", currency: .eur)))
        let prepared = try reverse(distribution.review.action.id, in: book, fixture: fixture)
        let reversed = try book.applying(prepared.command, at: fixture.instant).book
        #expect(
            try reversed.balance(for: account, asOf: fixture.day).basis == .anchored(Money("500", currency: .eur)))
        let event = try #require(reversed.events.first { $0.id == distribution.review.event?.id })
        #expect(!event.metadata.state.hasFinancialEffect)
        let group = try #require(reversed.trash.first { $0.priorEvents.contains { $0.id == event.id } })
        let restore = try fixture.command(
            "restore", [.restore(group.group.id)],
            identity: .init(
                payloadDigest: "restore",
                expectedRevisions: [
                    .init(
                        target: .event(.init(spaceID: fixture.space, id: event.id)), revision: event.metadata.revision)
                ]))
        #expect(throws: DomainValidationError.self) { try reversed.applying(restore, at: fixture.instant) }
        #expect(try LedgerArchive.decode(LedgerArchive.encode(reversed), spaceID: fixture.space) == reversed)
    }

    @Test func aCorrectionReversalRemovesTheAddedLotUnlessALaterSaleUsesIt() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let corrected = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .correction(quantity: .init("12"), addedCost: Money("30", currency: .eur)))
        let book = try read.ledger.applying(corrected.command, at: fixture.instant).book
        let prepared = try reverse(corrected.review.action.id, in: book, fixture: fixture)
        #expect(prepared.quantityAfter == (try ExactDecimal("10")))
        let reversed = try book.applying(prepared.command, at: fixture.instant).book
        let value = try InvestmentEngine.evaluate(
            reversed.capital.holdings[0], read: fixture.read(reversed), cutoff: fixture.day, at: fixture.instant)
        #expect(value.holding.value?.currentBasis?.value == (try ExactRational(ExactDecimal("100"))))
        #expect(value.cost.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("10")])
        #expect(try LedgerRestore.rebuild(reversed, destination: SpaceID()).book.capital.holdings.count == 1)

        // A later sale that takes 11 units uses the added lot, so the correction is part of later history.
        let later = try fixture.day.adding(days: 1)
        let sold = try ActionReversalFixture.trade(
            fixture, read: fixture.read(book), side: .sell, quantity: "11", gross: "121", fee: "0", on: later)
        #expect(throws: DomainValidationError.investmentReversalBlocked) {
            try reverse(corrected.review.action.id, in: sold, fixture: fixture, cutoff: later)
        }
    }

    @Test func aLaterTradeBlocksTheReversalOfAnEarlierSplit() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let split = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .split(numerator: .init("2"), denominator: .init("1")))
        let book = try read.ledger.applying(split.command, at: fixture.instant).book
        let later = try fixture.day.adding(days: 1)
        let bought = try ActionReversalFixture.trade(
            fixture, read: fixture.read(book), side: .buy, quantity: "1", gross: "10", fee: "0", on: later)
        #expect(throws: DomainValidationError.investmentReversalBlocked) {
            try reverse(split.review.action.id, in: bought, fixture: fixture, cutoff: later)
        }
    }

    @Test func aCorrectionDownReversalRestoresTheLotsAndBasis() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        for quantity in ["3", "0"] {
            let corrected = try InvestmentActionFixture.prepare(
                fixture, read: read, kind: .correction(quantity: .init(quantity), addedCost: nil))
            let book = try read.ledger.applying(corrected.command, at: fixture.instant).book
            let prepared = try reverse(corrected.review.action.id, in: book, fixture: fixture)
            #expect(prepared.quantityBefore == (try ExactDecimal(quantity)))
            #expect(prepared.quantityAfter == (try ExactDecimal("10")))
            let reversed = try book.applying(prepared.command, at: fixture.instant).book
            let value = try InvestmentEngine.evaluate(
                reversed.capital.holdings[0], read: fixture.read(reversed), cutoff: fixture.day, at: fixture.instant)
            #expect(value.holding.value?.currentBasis?.value == (try ExactRational(ExactDecimal("100"))))
            #expect(value.cost.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("10")])
            #expect(reversed.capital.holdings[0].records.basisTreatments.isEmpty)
            #expect(reversed.capital.holdings[0].records.corporateLots.isEmpty)
        }
    }

    @Test func aTradeOnTheActionDayBlocksTheReversal() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let split = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .split(numerator: .init("2"), denominator: .init("1")))
        let book = try read.ledger.applying(split.command, at: fixture.instant).book
        let bought = try ActionReversalFixture.trade(
            fixture, read: fixture.read(book), side: .buy, quantity: "1", gross: "10", fee: "0", on: fixture.day)
        #expect(throws: DomainValidationError.investmentReversalBlocked) {
            try reverse(split.review.action.id, in: bought, fixture: fixture)
        }
    }

    @Test func aRetainedReversalRebuildsItsFactsAndRestoreKeepsTheRemovedRecords() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let distribution = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .distribution(amount: Money("12.50", currency: .eur), unit: unit))
        let book = try read.ledger.applying(distribution.command, at: fixture.instant).book
        let source = try fixture.read(book)
        let prepared = try reverse(distribution.review.action.id, in: book, fixture: fixture, reason: "Statement")
        let retained = try NativeReviewedLedgerCommand(
            command: prepared.command, source: source, preparedAt: fixture.instant)
        let rebuilt = try NativeActionReversalPreparation.retained(retained, read: source)
        #expect(rebuilt.command == prepared.command)
        #expect(rebuilt.quantityAfter == prepared.quantityAfter)
        #expect(rebuilt.projection.balances == prepared.projection.balances)
        let reversed = try book.applying(prepared.command, at: fixture.instant).book
        #expect(throws: DomainValidationError.self) {
            try NativeActionReversalPreparation.retained(retained, read: fixture.read(reversed))
        }
        let restored = try LedgerRestore.rebuild(reversed, destination: SpaceID()).book
        // Restore gives records new identities, so it compares the removed cash and its trash group by count.
        let removed: (LedgerBook) -> Int = { book in book.events.filter { !$0.metadata.state.hasFinancialEffect }.count
        }
        #expect(removed(reversed) == 1)
        #expect(removed(restored) == removed(reversed))
        #expect(restored.trash.count == reversed.trash.count)
        #expect(restored.capital.assets[0].actions.map(\.metadata.state.hasFinancialEffect) == [false])
    }

    private func reverse(
        _ action: EntityID<CorporateAction>, in book: LedgerBook, fixture: NativeLedgerFixture,
        reason: String = "Synthetic reversal", cutoff: FinancialDate? = nil
    ) throws -> NativeActionReversalPrepared {
        let day = cutoff ?? fixture.day
        let instant = fixture.instant.addingTimeInterval(Double(fixture.day.days(to: day)) * 86_400)
        return try NativeActionReversalPreparation.prepare(
            position: book.capital.holdings[0].position.id, action: action, reason: reason,
            read: fixture.read(book), deviceID: fixture.device, operationID: UUID(), at: instant, cutoff: day,
            timeZoneIdentifier: "UTC")
    }
}

enum ActionReversalFixture {
    /// Applies one trade on a later day through the public trade preparation and returns the accepted book.
    static func trade(
        _ fixture: NativeLedgerFixture, read: FinancialEngineRead, side: TradeSide, quantity: String, gross: String,
        fee: String, on date: FinancialDate
    ) throws -> LedgerBook {
        var input = NativeInvestmentTradeInput(
            source: read.ledger.capital.holdings[0], side: side, cutoff: date, timeZoneIdentifier: "UTC")
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        input.date = date
        let instant = fixture.instant.addingTimeInterval(Double(fixture.day.days(to: date)) * 86_400)
        let prepared = try NativeInvestmentTradePreparation.prepare(
            input,
            amounts: .init(
                quantity: .init(quantity), gross: Money(gross, currency: .eur), fees: Money(fee, currency: .eur)),
            read: read, deviceID: fixture.device, at: instant)
        return try read.ledger.applying(prepared.command, at: instant).book
    }
}
