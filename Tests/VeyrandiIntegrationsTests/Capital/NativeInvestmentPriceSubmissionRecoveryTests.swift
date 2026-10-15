import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

extension NativeInvestmentPriceSubmissionTests {
    @Test(arguments: [false, true])
    func lostReviewAcknowledgementReconcilesOriginalBeforeDispatch(lookupUnavailable: Bool) async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try await priced(fixture), prepared = try correction(fixture, source: source)
        let actual = try reviewStore(fixture)
        let boundary = PriceReviewAcknowledgementBoundary(actual: actual, failsLookup: lookupUnavailable)
        let submitting = try session(fixture, repository: fixture.repository, reviews: boundary)
        await submitting.load()
        let dispatch = prepared.quote.basis.observedAt.addingTimeInterval(5)
        let saved = await NativeInvestmentPriceSubmission.submit(prepared, ledger: submitting, at: dispatch)
        let original = try #require(await boundary.savedOriginal)
        #expect(original.command == prepared.command && original.preparedAt == prepared.quote.basis.observedAt)
        if lookupUnavailable {
            #expect(!saved)
            #expect(try await fixture.repository.read(spaceID: source.basis.spaceID) == source)
            #expect(
                try await actual.lookup(operationID: original.operationID, spaceID: source.basis.spaceID) == original)
            let reopened = try repository(fixture, basis: source.basis)
            let resumed = try session(fixture, repository: reopened, reviews: actual)
            await resumed.load()
            #expect(
                await NativeInvestmentPriceSubmission.submit(
                    prepared, ledger: resumed, at: dispatch.addingTimeInterval(5)))
        } else {
            #expect(saved)
        }
        let accepted = try await fixture.repository.read(spaceID: source.basis.spaceID)
        #expect(accepted.ledger.journal.filter { $0.command == prepared.command }.count == 1)
        #expect(
            accepted.ledger.events == source.ledger.events
                && accepted.ledger.capital.holdings == source.ledger.capital.holdings)
    }

    @Test func lostFinancialAcknowledgementAndSavedRetryPreserveExactCommand() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try await priced(fixture), prepared = try correction(fixture, source: source)
        let actual = try SwiftDataLedgerRepository(
            storeURL: fixture.root.appending(path: "ledger.sqlite"), spaceID: source.basis.spaceID,
            localOwner: .init(id: source.basis.principal, displayName: "Synthetic submission owner"),
            commitObserver: { stage in
                if stage == .afterSaveBeforeAcknowledgement { throw NativeSubmissionFailure.storage }
            })
        let reviews = try reviewStore(fixture), submitting = try session(fixture, repository: actual, reviews: reviews)
        await submitting.load()
        let dispatch = prepared.quote.basis.observedAt.addingTimeInterval(5)
        #expect(await NativeInvestmentPriceSubmission.submit(prepared, ledger: submitting, at: dispatch))
        let accepted = try await actual.read(spaceID: source.basis.spaceID)
        #expect(accepted.ledger.journal.filter { $0.command == prepared.command }.count == 1)
        #expect(accepted.ledger.capital.assets[0].quotes[0].basis.observedAt == prepared.quote.basis.observedAt)
        let reopened = try repository(fixture, basis: source.basis)
        let resumed = try session(fixture, repository: reopened, reviews: reviews)
        await resumed.load()
        #expect(
            await NativeInvestmentPriceSubmission.submit(prepared, ledger: resumed, at: dispatch.addingTimeInterval(5)))
        #expect(try await reopened.read(spaceID: source.basis.spaceID) == accepted)
        #expect(try await reviews.read(spaceID: source.basis.spaceID).isEmpty)
    }
}

/// Controlled failed ACK/read boundary only; underlying rows and all financial execution are real adapters.
private actor PriceReviewAcknowledgementBoundary: NativeLedgerCommandReviewStore {
    let actual: SwiftDataLedgerCommandReviewStore
    let failsLookup: Bool
    private var used = false
    private var failNextLookup = false
    private(set) var savedOriginal: NativeReviewedLedgerCommand?
    init(actual: SwiftDataLedgerCommandReviewStore, failsLookup: Bool) {
        self.actual = actual; self.failsLookup = failsLookup
    }
    func read(spaceID: SpaceID) async throws -> [NativeReviewedLedgerCommand] {
        try await actual.read(spaceID: spaceID)
    }
    func lookup(operationID: UUID, spaceID: SpaceID) async throws -> NativeReviewedLedgerCommand? {
        if failNextLookup { failNextLookup = false; throw NativeSubmissionFailure.storage }
        return try await actual.lookup(operationID: operationID, spaceID: spaceID)
    }
    func retain(_ review: NativeReviewedLedgerCommand) async throws {
        try await actual.retain(review)
        if !used {
            used = true; failNextLookup = failsLookup
            savedOriginal = try await actual.lookup(operationID: review.operationID, spaceID: review.basis.spaceID)
            throw NativeSubmissionFailure.storage
        }
    }
    func acknowledge(_ review: NativeReviewedLedgerCommand, accepted: FinancialEngineRead) async throws {
        try await actual.acknowledge(review, accepted: accepted)
    }
}
