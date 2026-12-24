import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeInvestmentTradeRecoveryTests {
    @Test func beforeSaveAndReadOnlyFailuresKeepTheWholeOriginalTradeRetryable() async throws {
        let fixture = try NativeLedgerFixture(); let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("trades.sqlite")
        let repository = try await seeded(fixture, url: url)
        let before = try await repository.read(spaceID: fixture.space)
        let review = try InvestmentTradeFixture.review(
            fixture, read: before, side: .buy, quantity: "5", gross: "60", fee: "2")
        let original = try command(review, fixture: fixture)
        let failed = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { if $0 == .beforeSave { throw DomainValidationError.conflict } }, clock: Date.init)
        await #expect(throws: DomainValidationError.conflict) {
            try await failed.commit(original, expectedBasis: before.basis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == before)
        let readOnly = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, allowsWrites: false, clock: Date.init)
        await #expect(throws: LedgerPersistenceError.readOnly) {
            try await readOnly.commit(original, expectedBasis: before.basis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == before)
        let accepted = try await repository.commit(original, expectedBasis: before.basis, at: fixture.instant)
        #expect(accepted.read.ledger.events.count == 1)
        #expect(accepted.read.ledger.capital.holdings[0].records.trades.count == 1)
        let cash = try Money("438", currency: .eur)
        #expect(
            try accepted.read.ledger.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(cash))
    }
    @Test func lostAcknowledgementReturnsTheOriginalTradeAndRejectsChangedPayload() async throws {
        let fixture = try NativeLedgerFixture(); let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("trades.sqlite")
        let repository = try await seeded(fixture, url: url)
        let before = try await repository.read(spaceID: fixture.space)
        let review = try InvestmentTradeFixture.review(
            fixture, read: before, side: .buy, quantity: "5", gross: "60", fee: "2")
        let original = try command(review, fixture: fixture)
        let interrupted = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { if $0 == .afterSaveBeforeAcknowledgement { throw DomainValidationError.conflict } },
            clock: Date.init)
        await #expect(throws: DomainValidationError.conflict) {
            try await interrupted.commit(original, expectedBasis: before.basis, at: fixture.instant)
        }
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let result = try await reopened.commit(
            original, expectedBasis: before.basis, at: fixture.instant.addingTimeInterval(86400))
        #expect(result.application.replayed)
        #expect(result.read.ledger.events.count == 1)
        #expect(result.read.ledger.capital.holdings[0].records.lots.count == 2)
        let changedReview = try InvestmentTradeFixture.review(
            fixture, read: before, side: .buy, quantity: "5", gross: "61", fee: "2")
        let changed = try LedgerCommand(
            identity: original.identity, operations: [.reviewedInvestmentTrade(changedReview)],
            authorDeviceID: original.authorDeviceID, detailedHistory: true)
        await #expect(throws: DomainValidationError.conflict) {
            try await reopened.commit(changed, expectedBasis: before.basis, at: fixture.instant)
        }
        #expect(try await reopened.read(spaceID: fixture.space) == result.read)
    }
    @Test func unknownOpeningBasisStaysUnknownAfterSaleRestartAndPrivateRestore() async throws {
        let fixture = try NativeLedgerFixture(); let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("trades.sqlite")
        let repository = try await seeded(fixture, url: url, knownCost: false)
        let before = try await repository.read(spaceID: fixture.space)
        let review = try InvestmentTradeFixture.review(
            fixture, read: before, side: .sell, quantity: "3", gross: "45", fee: "1")
        _ = try await repository.commit(
            command(review, fixture: fixture), expectedBasis: before.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let read = try await reopened.read(spaceID: fixture.space)
        let holding = read.ledger.capital.holdings[0]
        let value = try InvestmentEngine.evaluate(
            holding, read: read.investments, cutoff: fixture.day, at: fixture.instant)
        let seven = try ExactDecimal("7"); let cash = try Money("544", currency: .eur)
        #expect(value.holding.value?.quantity == seven)
        #expect(value.holding.value?.currentBasis == nil)
        #expect(value.cost.value?.realized[.init(spaceID: fixture.space, id: review.trade.id)]?.realizedGain == nil)
        #expect(value.cost.gaps.contains("unknown realized gain"))
        #expect(
            try read.ledger.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis == .anchored(cash))
        let restored = try LedgerRestore.rebuild(read.ledger, destination: SpaceID())
        #expect(restored.book.capital.holdings[0].position.basis.cost == nil)
        #expect(restored.book.capital.holdings[0].records.disposals.count == 1)
        #expect(restored.book.journal.isEmpty)
    }
    private func directory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true); return url
    }
    private func seeded(
        _ fixture: NativeLedgerFixture, url: URL, knownCost: Bool = true
    ) async throws -> SwiftDataLedgerRepository {
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        let source = try InvestmentTradeFixture.read(fixture, cost: knownCost ? "100" : nil)
        _ = try await repository.commit(
            fixture.command(
                "owner",
                [
                    .investmentAsset(source.ledger.capital.assets[0]),
                    .investmentHolding(source.ledger.capital.holdings[0]),
                ]), expectedBasis: repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        return repository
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
