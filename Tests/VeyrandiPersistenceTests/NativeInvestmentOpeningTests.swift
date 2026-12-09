import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeInvestmentOpeningTests {
    @Test func noncashOpeningCorrectionKeepsLotAndExactOriginalCostAcrossRestartAndReplay() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("opening-correction.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let before = try await OpeningCorrectionFixture.install(fixture, repository: repository)
        let review = try OpeningCorrectionFixture.review(fixture, read: before)
        let projection = try InvestmentOpeningProjection.evaluate(review, read: before, at: fixture.instant)
        let exactCost = try ExactRational(ExactDecimal("0.0001"))
        #expect(projection.after.holding.value?.currentBasis?.value == exactCost)
        #expect(projection.after.holding.value?.ownership == review.opening.ownership)
        let command = try OpeningCorrectionFixture.command(review, fixture: fixture)
        let accepted = try await repository.commit(command, expectedBasis: before.basis, at: fixture.instant)
        let current = accepted.read.ledger.capital.holdings[0]
        #expect(current.position.id == review.source.position.id)
        #expect(current.records.lots[0].id == review.source.records.lots[0].id)
        #expect(current.position.basis == review.opening)
        #expect(current.records.lots[0].basis.cost == review.opening.cost)
        #expect(current.records.lots[0].basis.acquired == review.opening.asOf)
        #expect(current.records.lots[0].metadata.revision != review.source.records.lots[0].metadata.revision)
        #expect(accepted.read.ledger.events == before.ledger.events)
        #expect(try accepted.read.ledger.balances(asOf: fixture.day) == before.ledger.balances(asOf: fixture.day))
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        #expect(try await reopened.read(spaceID: fixture.space) == accepted.read)
        let replay = try await reopened.commit(
            command, expectedBasis: before.basis, at: fixture.instant.addingTimeInterval(86400))
        #expect(replay.application.replayed); #expect(replay.application.result == accepted.application.result)
        #expect(
            try LedgerArchive.decode(LedgerArchive.encode(accepted.read.ledger), spaceID: fixture.space)
                == accepted.read.ledger)
        let restored = try LedgerRestore.rebuild(accepted.read.ledger, destination: SpaceID())
        #expect(restored.book.capital.holdings[0].position.basis == review.opening)
        #expect(restored.book.capital.holdings[0].records.lots[0].basis.cost == review.opening.cost)
        #expect(restored.book.journal.isEmpty)
        #expect(!restored.book.execution.importedReceipts.isEmpty)
        #expect(
            try LedgerArchive.decode(LedgerArchive.encode(restored.book), spaceID: restored.book.spaceID)
                == restored.book)
    }
}

struct OpeningCorrectionFixture {
    static func install(
        _ fixture: NativeLedgerFixture, repository: SwiftDataLedgerRepository
    ) async throws -> FinancialEngineRead {
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        let model = try InvestmentTradeFixture.read(fixture)
        _ = try await repository.commit(
            fixture.command(
                "opening owner",
                [
                    .investmentAsset(model.ledger.capital.assets[0]),
                    .investmentHolding(model.ledger.capital.holdings[0]),
                ]),
            expectedBasis: repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        return try await repository.read(spaceID: fixture.space)
    }
    static func review(
        _ fixture: NativeLedgerFixture, read: FinancialEngineRead, quantity: String = "12", cost: String? = "0.0001"
    ) throws -> ReviewedInvestmentOpening {
        let source = read.ledger.capital.holdings[0]
        return try .init(
            basis: read.basis, source: source,
            opening: .init(
                quantity: .init(quantity), ownership: .init("0.5"), cost: cost.map { try Money($0, currency: .eur) },
                asOf: fixture.day.adding(days: -2), costPolicy: .average),
            costCurrency: .eur, account: .init(spaceID: fixture.space, id: fixture.source.id),
            openingLotID: source.records.lots[0].id,
            cutoff: fixture.day, timeZoneIdentifier: "UTC")
    }
    static func command(
        _ review: ReviewedInvestmentOpening, fixture: NativeLedgerFixture, identity: CommandIdentity? = nil
    ) throws -> LedgerCommand {
        let expected = ExpectedLedgerRevision(
            target: .assetPosition(.init(spaceID: fixture.space, id: review.source.position.id)),
            revision: review.source.position.metadata.revision)
        return try fixture.command(
            "opening correction", [.reviewedInvestmentOpening(review)],
            identity: identity ?? CommandIdentity(payloadDigest: UUID().uuidString, expectedRevisions: [expected]),
            detailed: true)
    }
}
