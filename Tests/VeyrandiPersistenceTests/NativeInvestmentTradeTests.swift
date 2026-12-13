import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeInvestmentTradeTests {
    @Test func reviewedBuyAndFIFOSaleAreAtomicDurableAndReplayExactlyOnce() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("investment-trades.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        let original = try InvestmentTradeFixture.read(fixture)
        let ownerCommand = try fixture.command(
            "owner",
            [
                .investmentAsset(original.ledger.capital.assets[0]),
                .investmentHolding(original.ledger.capital.holdings[0]),
            ])
        _ = try await repository.commit(
            ownerCommand, expectedBasis: repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        let before = try await repository.read(spaceID: fixture.space)
        let buy = try InvestmentTradeFixture.review(
            fixture, read: before, side: .buy, quantity: "5", gross: "60", fee: "2")
        let buyCommand = try command(buy, fixture: fixture)
        let bought = try await repository.commit(buyCommand, expectedBasis: before.basis, at: fixture.instant)
        let fifteen = try ExactDecimal("15"); let fullCost = try ExactRational(ExactDecimal("162"))
        let calculated = try InvestmentEngine.evaluate(
            bought.read.ledger.capital.holdings[0], read: bought.read.investments, cutoff: fixture.day,
            at: fixture.instant)
        #expect(calculated.holding.value?.quantity == fifteen)
        #expect(calculated.holding.value?.currentBasis?.value == fullCost)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        #expect(try await reopened.read(spaceID: fixture.space) == bought.read)
        let replay = try await reopened.commit(
            buyCommand, expectedBasis: before.basis, at: fixture.instant.addingTimeInterval(86400))
        #expect(replay.application.replayed); #expect(replay.application.result == bought.application.result)
        let sell = try InvestmentTradeFixture.review(
            fixture, read: bought.read, side: .sell, quantity: "3", gross: "45", fee: "1")
        let sold = try await reopened.commit(
            command(sell, fixture: fixture), expectedBasis: bought.read.basis, at: fixture.instant)
        let holding = sold.read.ledger.capital.holdings[0]
        let current = try InvestmentEngine.evaluate(
            holding, read: sold.read.investments, cutoff: fixture.day, at: fixture.instant)
        let twelve = try ExactDecimal("12"); let remaining = try ExactRational(ExactDecimal("132"))
        let gain = try ExactRational(ExactDecimal("14"))
        #expect(current.holding.value?.quantity == twelve)
        #expect(current.holding.value?.currentBasis?.value == remaining)
        #expect(
            current.cost.value?.realized[.init(spaceID: fixture.space, id: sell.trade.id)]?.realizedGain?.value == gain)
        let cash = try Money("482", currency: .eur)
        #expect(
            try sold.read.ledger.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(cash))
        #expect(sold.read.ledger.events.count == 2); #expect(holding.records.movements.count == 2)
        #expect(holding.records.trades.count == 2); #expect(holding.records.lots.count == 2)
        #expect(
            try LedgerArchive.decode(LedgerArchive.encode(sold.read.ledger), spaceID: fixture.space) == sold.read.ledger
        )
        let restored = try LedgerRestore.rebuild(sold.read.ledger, destination: SpaceID())
        #expect(restored.book.capital.holdings[0].records.trades.count == 2)
        #expect(restored.book.journal.isEmpty)
        #expect(
            try LedgerArchive.decode(LedgerArchive.encode(restored.book), spaceID: restored.book.spaceID)
                == restored.book)
    }
    private func command(_ review: ReviewedInvestmentTrade, fixture: NativeLedgerFixture) throws -> LedgerCommand {
        let expected = ExpectedLedgerRevision(
            target: .assetPosition(.init(spaceID: fixture.space, id: review.source.position.id)),
            revision: review.source.position.metadata.revision)
        let identity = try CommandIdentity(
            payloadDigest: review.trade.id.rawValue.uuidString, expectedRevisions: [expected])
        return try fixture.command(
            "trade " + review.trade.id.rawValue.uuidString, [.reviewedInvestmentTrade(review)], identity: identity,
            detailed: true)
    }
}
