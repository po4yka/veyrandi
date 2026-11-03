import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeInvestmentReversalTests {
    @Test func reversingABuyRestoresQuantityAndCashAndKeepsTheReason() throws {
        let fixture = try NativeLedgerFixture()
        let (read, trades) = try InvestmentReversalFixture.traded(fixture, [.buy("5", "60", "2")])
        let prepared = try InvestmentReversalFixture.prepare(
            fixture, read: read, trade: trades[0], reason: "  Duplicate entry ")
        #expect(prepared.quantityBefore == (try ExactDecimal("15")))
        #expect(prepared.quantityAfter == (try ExactDecimal("10")))
        #expect(prepared.command.reason == "Duplicate entry")
        #expect(prepared.command.detailedHistory)
        let book = try read.ledger.applying(prepared.command, at: fixture.instant).book
        let holding = book.capital.holdings[0]
        let value = try InvestmentEngine.evaluate(
            holding, read: fixture.read(book), cutoff: fixture.day, at: fixture.instant)
        #expect(value.holding.value?.quantity == (try ExactDecimal("10")))
        #expect(value.holding.value?.currentBasis?.value == (try ExactRational(ExactDecimal("100"))))
        let cash = try Money("500", currency: .eur)
        #expect(try book.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis == .anchored(cash))
        let trade = try #require(holding.records.trades.first { $0.id == trades[0] })
        #expect(!trade.metadata.state.hasFinancialEffect)
        #expect(holding.records.movements.allSatisfy { !$0.metadata.state.hasFinancialEffect })
        #expect(holding.records.lots.filter { !$0.metadata.state.hasFinancialEffect }.count == 1)
        let event = try #require(book.events.first { $0.id == trade.cashEvent.id })
        #expect(!event.metadata.state.hasFinancialEffect)
        #expect(event.components.allSatisfy { !$0.metadata.state.hasFinancialEffect })
        #expect(event.movements.allSatisfy { !$0.metadata.state.hasFinancialEffect })
        #expect(book.trash.count == 1); #expect(book.trash[0].priorEvents.map(\.id) == [event.id])
        let position = LedgerEntityReference.assetPosition(.init(spaceID: fixture.space, id: holding.position.id))
        #expect(book.revisions.last { $0.target == position }?.detailedChange?.reason == "Duplicate entry")
        #expect(try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: fixture.space) == book)
        let restored = try LedgerRestore.rebuild(book, destination: SpaceID())
        #expect(restored.book.capital.holdings[0].records.trades.allSatisfy { !$0.metadata.state.hasFinancialEffect })
        #expect(throws: DomainValidationError.investmentTradeUnavailable) {
            try InvestmentReversalFixture.prepare(fixture, read: fixture.read(book), trade: trades[0])
        }
        let restore = try fixture.command(
            "restore", [.restore(book.trash[0].group.id)],
            identity: .init(
                payloadDigest: "restore",
                expectedRevisions: [
                    .init(
                        target: .event(.init(spaceID: fixture.space, id: event.id)), revision: event.metadata.revision),
                ]))
        #expect(throws: DomainValidationError.invalidState("investment cash requires reviewed command")) {
            try book.applying(restore, at: fixture.instant)
        }
    }

    @Test func reversingASaleReturnsTheQuantityAndRemovesItsDisposals() throws {
        let fixture = try NativeLedgerFixture()
        let (read, trades) = try InvestmentReversalFixture.traded(fixture, [.sell("3", "45", "1")])
        let prepared = try InvestmentReversalFixture.prepare(fixture, read: read, trade: trades[0])
        #expect(prepared.quantityBefore == (try ExactDecimal("7")))
        #expect(prepared.quantityAfter == (try ExactDecimal("10")))
        let book = try read.ledger.applying(prepared.command, at: fixture.instant).book
        let records = book.capital.holdings[0].records
        #expect(!records.disposals.isEmpty)
        #expect(records.disposals.allSatisfy { !$0.metadata.state.hasFinancialEffect })
        #expect(records.lots.allSatisfy { $0.metadata.state.hasFinancialEffect })
        let cash = try Money("500", currency: .eur)
        #expect(try book.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis == .anchored(cash))
    }

    @Test func aBuyWhoseLotALaterSaleUsesIsRefusedUntilTheSaleIsReversed() throws {
        let fixture = try NativeLedgerFixture()
        let (read, trades) = try InvestmentReversalFixture.traded(
            fixture, [.buy("5", "60", "2"), .sell("12", "150", "1")])
        #expect(throws: DomainValidationError.investmentReversalBlocked) {
            try InvestmentReversalFixture.prepare(fixture, read: read, trade: trades[0])
        }
        let sale = try InvestmentReversalFixture.prepare(fixture, read: read, trade: trades[1])
        let afterSale = try fixture.read(read.ledger.applying(sale.command, at: fixture.instant).book)
        let buy = try InvestmentReversalFixture.prepare(fixture, read: afterSale, trade: trades[0])
        #expect(buy.quantityAfter == (try ExactDecimal("10")))
    }

    @Test func aMissingTradeOrAnEmptyReasonIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let (read, trades) = try InvestmentReversalFixture.traded(fixture, [.buy("5", "60", "2")])
        #expect(throws: DomainValidationError.investmentTradeUnavailable) {
            try InvestmentReversalFixture.prepare(fixture, read: read, trade: .init())
        }
        #expect(throws: DomainValidationError.invalidValue("investment reversal reason")) {
            try InvestmentReversalFixture.prepare(fixture, read: read, trade: trades[0], reason: "  ")
        }
        #expect(throws: DomainValidationError.invalidValue("investment reversal reason")) {
            try InvestmentReversalFixture.prepare(
                fixture, read: read, trade: trades[0], reason: String(repeating: "a", count: 201))
        }
    }

    @Test func plainTrashOfATradeCashEventStaysRefused() throws {
        let fixture = try NativeLedgerFixture()
        let (read, trades) = try InvestmentReversalFixture.traded(fixture, [.buy("5", "60", "2")])
        let trade = try #require(read.ledger.capital.holdings[0].records.trades.first { $0.id == trades[0] })
        let event = try #require(read.ledger.events.first { $0.id == trade.cashEvent.id })
        let trash = try fixture.command(
            "trash", [.trashEvents([event.id])],
            identity: .init(
                payloadDigest: "trash",
                expectedRevisions: [
                    .init(
                        target: .event(.init(spaceID: fixture.space, id: event.id)), revision: event.metadata.revision),
                ]))
        #expect(throws: DomainValidationError.missingReference("movement cash event")) {
            try read.ledger.applying(trash, at: fixture.instant)
        }
    }

    @Test func aReversalCommandNeedsItsReasonAndStandsAlone() throws {
        let fixture = try NativeLedgerFixture()
        let (read, trades) = try InvestmentReversalFixture.traded(fixture, [.buy("5", "60", "2")])
        let prepared = try InvestmentReversalFixture.prepare(fixture, read: read, trade: trades[0])
        let withoutReason = try LedgerCommand(
            identity: prepared.command.identity, operations: prepared.command.operations,
            authorDeviceID: fixture.device, detailedHistory: true)
        #expect(throws: DomainValidationError.invalidValue("investment reversal requires separate review")) {
            try read.ledger.applying(withoutReason, at: fixture.instant)
        }
    }

    @Test func theOpeningCanChangeAfterEveryTradeIsReversed() throws {
        let fixture = try NativeLedgerFixture()
        let (read, trades) = try InvestmentReversalFixture.traded(fixture, [.buy("5", "60", "2")])
        let opening = try NativeInvestmentOpening(
            quantity: .init("12"), ownershipPercent: .init("50"), cost: Money("120", currency: .eur))
        let active = NativeInvestmentOpeningCorrectionInput(
            source: read.ledger.capital.holdings[0], cutoff: fixture.day, timeZoneIdentifier: "UTC")
        #expect(throws: DomainValidationError.invalidState("investment opening has retained history")) {
            try NativeInvestmentOpeningPreparation.prepare(
                active, opening: opening, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        let reversal = try InvestmentReversalFixture.prepare(fixture, read: read, trade: trades[0])
        let reversed = try fixture.read(read.ledger.applying(reversal.command, at: fixture.instant).book)
        let input = NativeInvestmentOpeningCorrectionInput(
            source: reversed.ledger.capital.holdings[0], cutoff: fixture.day, timeZoneIdentifier: "UTC")
        let prepared = try NativeInvestmentOpeningPreparation.prepare(
            input, opening: opening, read: reversed, deviceID: fixture.device, at: fixture.instant)
        let book = try reversed.ledger.applying(prepared.command, at: fixture.instant).book
        let records = book.capital.holdings[0].records
        #expect(records.trades.map(\.id) == [trades[0]])
        #expect(records.lots.count == 2)
        let value = try InvestmentEngine.evaluate(
            book.capital.holdings[0], read: fixture.read(book), cutoff: fixture.day, at: fixture.instant)
        #expect(value.holding.value?.quantity == (try ExactDecimal("12")))
    }

    @Test func aRetainedReversalSurvivesTheReviewStoreAndRebuildsItsFacts() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let (read, trades) = try InvestmentReversalFixture.traded(fixture, [.buy("5", "60", "2")])
        let prepared = try InvestmentReversalFixture.prepare(fixture, read: read, trade: trades[0])
        let review = try NativeReviewedLedgerCommand(
            command: prepared.command, source: read, preparedAt: prepared.preparedAt)
        let url = folder.appendingPathComponent("reviews.sqlite")
        try await SwiftDataLedgerCommandReviewStore(storeURL: url, spaceID: fixture.space).retain(review)
        let reopened = try SwiftDataLedgerCommandReviewStore(storeURL: url, spaceID: fixture.space)
        #expect(try await reopened.read(spaceID: fixture.space) == [review])
        #expect(try NativeInvestmentReversalPreparation.retained(review, read: read) == prepared)
    }
}

enum InvestmentReversalFixture {
    struct Step {
        let side: TradeSide
        let quantity: String
        let gross: String
        let fee: String
        static func buy(_ quantity: String, _ gross: String, _ fee: String) -> Self {
            .init(side: .buy, quantity: quantity, gross: gross, fee: fee)
        }
        static func sell(_ quantity: String, _ gross: String, _ fee: String) -> Self {
            .init(side: .sell, quantity: quantity, gross: gross, fee: fee)
        }
    }
    /// Applies each trade in order on the synthetic holding of 10 units and returns the read and the trade IDs.
    static func traded(
        _ fixture: NativeLedgerFixture, _ trades: [Step]
    ) throws -> (FinancialEngineRead, [EntityID<Trade>]) {
        var read = try InvestmentTradeFixture.read(fixture)
        var ids: [EntityID<Trade>] = []
        for step in trades {
            let review = try InvestmentTradeFixture.review(
                fixture, read: read, side: step.side, quantity: step.quantity, gross: step.gross, fee: step.fee)
            let expected = ExpectedLedgerRevision(
                target: .assetPosition(.init(spaceID: fixture.space, id: review.source.position.id)),
                revision: review.source.position.metadata.revision)
            let command = try fixture.command(
                "trade", [.reviewedInvestmentTrade(review)],
                identity: .init(payloadDigest: "trade", expectedRevisions: [expected]), detailed: true)
            read = try fixture.read(read.ledger.applying(command, at: fixture.instant).book)
            ids.append(review.trade.id)
        }
        return (read, ids)
    }

    static func prepare(
        _ fixture: NativeLedgerFixture, read: FinancialEngineRead, trade: EntityID<Trade>,
        reason: String = "Duplicate entry"
    ) throws -> NativeInvestmentReversalPrepared {
        try NativeInvestmentReversalPreparation.prepare(
            position: read.ledger.capital.holdings[0].position.id, trade: trade, reason: reason, read: read,
            deviceID: fixture.device, operationID: UUID(), at: fixture.instant, cutoff: fixture.day,
            timeZoneIdentifier: "UTC")
    }
}
