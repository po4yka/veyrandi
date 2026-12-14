import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@MainActor
struct NativeInvestmentPriceSubmissionTests {
    @Test func delayedFailedSaveReopensOriginalReviewAndAcceptsSameCommandOnce() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try await priced(fixture)
        let prepared = try correction(fixture, source: source)
        let dispatch = prepared.quote.basis.observedAt.addingTimeInterval(5)
        fixture.fault.enabled.withLock { $0 = true }
        #expect(!(await NativeInvestmentPriceSubmission.submit(prepared, ledger: fixture.session, at: dispatch)))
        #expect(try await fixture.repository.read(spaceID: source.basis.spaceID) == source)
        let reviews = try reviewStore(fixture)
        let retained = try #require(
            try await reviews.lookup(
                operationID: prepared.command.identity.operationID, spaceID: source.basis.spaceID))
        #expect(retained.preparedAt == prepared.quote.basis.observedAt)
        #expect(retained.command == prepared.command && retained.basis == prepared.expectedBasis)
        #expect(try NativeInvestmentRetainedPreparation.price(retained, read: source) == prepared)
        let reopened = try repository(fixture, basis: source.basis)
        let restarted = try session(fixture, repository: reopened, reviews: reviews)
        await restarted.load()
        #expect(restarted.pendingReviews == [retained])
        #expect(
            await NativeInvestmentPriceSubmission.submit(
                prepared, ledger: restarted, at: dispatch.addingTimeInterval(3)))
        let accepted = try await reopened.read(spaceID: source.basis.spaceID)
        #expect(accepted.ledger.events == source.ledger.events)
        #expect(accepted.ledger.capital.holdings == source.ledger.capital.holdings)
        #expect(accepted.ledger.journal.filter { $0.command == prepared.command }.count == 1)
        #expect(accepted.ledger.capital.assets[0].quotes[0].basis.unitPrice == prepared.quote.basis.unitPrice)
        #expect(try await reviews.read(spaceID: source.basis.spaceID).isEmpty)
        #expect(
            await NativeInvestmentPriceSubmission.submit(
                prepared, ledger: restarted, at: dispatch.addingTimeInterval(8)))
        #expect(try await reopened.read(spaceID: source.basis.spaceID) == accepted)
    }

    @Test func explicitRetentionFailurePreventsFinancialDispatch() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try await priced(fixture), prepared = try correction(fixture, source: source)
        let readOnly = try SwiftDataLedgerCommandReviewStore(
            storeURL: fixture.root.appending(path: "reviews.sqlite"), spaceID: source.basis.spaceID,
            storageAllowsSave: false)
        let blocked = try session(fixture, repository: fixture.repository, reviews: readOnly)
        await blocked.load()
        #expect(
            !(await NativeInvestmentPriceSubmission.submit(
                prepared, ledger: blocked, at: prepared.quote.basis.observedAt.addingTimeInterval(5))))
        #expect(blocked.failure == .save)
        #expect(try await fixture.repository.read(spaceID: source.basis.spaceID) == source)
        let retained = try await readOnly.lookup(
            operationID: prepared.command.identity.operationID, spaceID: source.basis.spaceID)
        #expect(retained == nil)
    }
}

extension NativeInvestmentPriceSubmissionTests {
    func priced(_ fixture: NativePlanningSubmissionFixture) async throws -> FinancialEngineRead {
        let read = try await fixture.repository.read(spaceID: fixture.session.spaceID)
        var input = NativeInvestmentInput(spaceID: read.basis.spaceID, cutoff: fixture.day)
        input.name = "Submission shares"; input.unitName = "shares"; input.currency = .eur
        let owner = try NativeInvestmentPreparation.prepare(
            input,
            opening: .init(quantity: .init("10"), ownershipPercent: .init("50"), cost: Money("100", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        let installed = try await fixture.repository.commit(
            owner.command, expectedBasis: read.basis, at: fixture.instant)
        var price = try NativeInvestmentPriceInput(source: installed.read.ledger.capital.assets[0], cutoff: fixture.day)
        price.currency = .eur
        let first = try NativeInvestmentPricePreparation.prepare(
            price, price: Money("20", currency: .eur), read: installed.read, deviceID: fixture.device,
            at: fixture.instant)
        let source = try await fixture.repository.commit(
            first.command, expectedBasis: installed.read.basis, at: fixture.instant
        ).read
        await fixture.session.load()
        return source
    }
    func correction(
        _ fixture: NativePlanningSubmissionFixture, source: FinancialEngineRead
    ) throws -> NativeInvestmentPricePrepared {
        let original = source.ledger.capital.assets[0], quote = try #require(original.quotes.first)
        let input = try NativeInvestmentPriceInput(source: original, cutoff: fixture.day, editing: quote)
        return try NativeInvestmentPricePreparation.prepare(
            input, price: Money("25", currency: .eur), read: source, deviceID: fixture.device,
            at: fixture.instant.addingTimeInterval(3))
    }
    func reviewStore(_ fixture: NativePlanningSubmissionFixture) throws -> SwiftDataLedgerCommandReviewStore {
        try .init(storeURL: fixture.root.appending(path: "reviews.sqlite"), spaceID: fixture.session.spaceID)
    }
    func repository(
        _ fixture: NativePlanningSubmissionFixture, basis: CalculationReadBasis
    ) throws -> SwiftDataLedgerRepository {
        try .init(
            storeURL: fixture.root.appending(path: "ledger.sqlite"), spaceID: basis.spaceID,
            localOwner: .init(id: basis.principal, displayName: "Synthetic submission owner"), clock: Date.init)
    }
    func session(
        _ fixture: NativePlanningSubmissionFixture, repository: SwiftDataLedgerRepository,
        reviews: any NativeLedgerCommandReviewStore, source: (any LedgerRepository)? = nil
    ) throws -> NativeLedgerSession {
        let actualReviews = try reviewStore(fixture)
        return try .init(
            repository: source ?? repository,
            draftStore: SwiftDataEntryDraftStore(
                storeURL: fixture.root.appending(path: "drafts.sqlite"), spaceID: fixture.session.spaceID),
            entryDefaultsStore: SwiftDataEntryDefaultsStore(storeURL: fixture.root.appending(path: "defaults.sqlite")),
            reviewStore: reviews,
            planningDraftStore: SwiftDataPlanningDraftStore(
                storeURL: fixture.root.appending(path: "planning.sqlite"), spaceID: fixture.session.spaceID),
            executor: SwiftDataReviewedCommandExecutor(ledger: repository, reviews: actualReviews),
            spaceID: fixture.session.spaceID, deviceID: fixture.device, now: Date.init)
    }
}
