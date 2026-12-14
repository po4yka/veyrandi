import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeInvestmentOwnerTests {
    @Test func holdingOwnerRetainsExactOriginalFactsWithoutCashOnRestartAndPrivateRestore() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("investment-ledger.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: try await repository.read(spaceID: fixture.space).basis, at: fixture.instant
        )
        let read = try await repository.read(spaceID: fixture.space)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let asset = try Asset(
            metadata: metadata,
            definition: .init(name: "Synthetic holding", kind: .share, unitName: "shares", quantityPrecision: 2))
        let position = try AssetPosition(
            metadata: metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(
                quantity: .init("10"), ownership: .init("0.5"), cost: Money("100", currency: .eur), asOf: fixture.day,
                costPolicy: .fifo))
        let lot = try CostLot(
            metadata: metadata, position: .init(spaceID: fixture.space, id: position.id),
            basis: .init(acquired: fixture.day, quantity: .init("10"), cost: Money("100", currency: .eur)))
        let holding = try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))
        let command = try fixture.command(
            "original holding", [.investmentAsset(.init(asset: asset)), .investmentHolding(holding)])
        let accepted = try await repository.commit(command, expectedBasis: read.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let result = try await reopened.read(spaceID: fixture.space)
        #expect(result == accepted.read)
        #expect(result.ledger.capital.assets.count == 1); #expect(result.ledger.capital.holdings == [holding])
        #expect(result.ledger.events.isEmpty)
        #expect(
            try result.ledger.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("500", currency: .eur)))
        let replay = try await reopened.commit(command, expectedBasis: read.basis, at: fixture.instant)
        #expect(replay.application.replayed); #expect(replay.application.result == accepted.application.result)
        #expect(try LedgerArchive.decode(LedgerArchive.encode(result.ledger), spaceID: fixture.space) == result.ledger)
        let initial = try InvestmentEngine.evaluate(
            holding, read: result.investments, cutoff: fixture.day, at: fixture.instant)
        let currentHolding = try #require(initial.holding.value)
        let ten = try ExactDecimal("10")
        #expect(currentHolding.quantity == ten)
        #expect(initial.valuation?.value == nil)
        #expect(initial.valuation?.gaps.contains("missing or stale price") == true)
        let quote = try PriceObservation(
            metadata: metadata, asset: position.asset,
            basis: .init(
                unitPrice: Money("20", currency: .eur), financialDate: fixture.day,
                observedAt: fixture.instant, origin: .manual))
        let selected = try InvestmentAsset(
            asset: asset, quotes: [quote],
            selectedQuote: .init(spaceID: fixture.space, id: quote.id))
        let expected = ExpectedLedgerRevision(
            target: .asset(position.asset), revision: result.ledger.capital.assets[0].asset.metadata.revision)
        let quoteCommand = try fixture.command(
            "explicit quote", [.investmentAsset(selected)],
            identity: .init(payloadDigest: "explicit quote", expectedRevisions: [expected]), detailed: true)
        let priced = try await repository.commit(quoteCommand, expectedBasis: result.basis, at: fixture.instant)
        let evaluated = try InvestmentEngine.evaluate(
            holding, read: priced.read.investments, cutoff: fixture.day, at: fixture.instant)
        let valuation = try #require(evaluated.valuation?.value)
        let owned = ExactRational(try ExactDecimal("100"))
        #expect(valuation.originalValue.value == owned)
        #expect(priced.read.ledger.events == result.ledger.events)
        #expect(priced.read.ledger.capital.holdings == result.ledger.capital.holdings)
        #expect(priced.read.ledger.capital.assets[0].quotes == [quote])
        let quoteArchive = try LedgerArchive.decode(LedgerArchive.encode(priced.read.ledger), spaceID: fixture.space)
        #expect(quoteArchive == priced.read.ledger)
        let restored = try LedgerRestore.rebuild(result.ledger, destination: SpaceID())
        #expect(restored.book.capital.holdings.count == 1)
        #expect(restored.book.capital.holdings[0].position.basis == position.basis)
        #expect(restored.book.capital.holdings[0].position.id != position.id)
        #expect(restored.book.capital.holdings[0].position.asset.id == restored.book.capital.assets[0].asset.id)
        #expect(restored.book.journal.isEmpty)
        #expect(
            try LedgerArchive.decode(LedgerArchive.encode(restored.book), spaceID: restored.book.spaceID)
                == restored.book)
    }
}
