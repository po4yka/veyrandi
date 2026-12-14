import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
@Suite("Cash budget review submission")
struct NativeCashBudgetReviewSubmissionTests {
    private struct Harness {
        let ledger: NativeLedgerSession
        let repository: EntryTestRepository
        let submission: NativeCashBudgetReviewSubmission
        let review: NativeCashBudgetReviewSubmission.Pending
        let instant = Date(timeIntervalSince1970: 1_000)
    }

    private func harness() async throws -> Harness {
        let space = SpaceID()
        let device = UUID()
        let instant = Date(timeIntervalSince1970: 1_000)
        let repository = try EntryTestRepository(LedgerBook(spaceID: space))
        let reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: EntryTestDraftStore(),
            entryDefaultsStore: EntryTestDefaultsStore(try .init()), reviewStore: reviews,
            planningDraftStore: NativeTestPlanningDraftStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: device, now: Date.init)
        await ledger.load()
        let terms = NativeAccountTerms(
            name: "Synthetic", type: .cash, opening: try Money("1000", currency: .eur),
            date: try FinancialDate(year: 2026, month: 10, day: 13))
        let command = try NativeAccountSetup().command(terms, spaceID: space, deviceID: device, instant: instant)
        let basis = try #require(ledger.financialRead).basis
        return Harness(
            ledger: ledger, repository: repository, submission: .init(ledger: ledger),
            review: .init(command: command, expectedBasis: basis))
    }

    @Test("The first review is held; the same review again is accepted, another one is refused")
    func prepareHoldsOneReview() async throws {
        let fixture = try await harness()
        #expect(fixture.submission.prepare(fixture.review))
        #expect(fixture.submission.pending == fixture.review)
        #expect(fixture.submission.prepare(fixture.review))
        let other = try NativeAccountSetup().command(
            NativeAccountTerms(
                name: "Other", type: .cash, opening: Money("5", currency: .eur),
                date: FinancialDate(year: 2026, month: 10, day: 14)),
            spaceID: fixture.ledger.spaceID, deviceID: UUID(), instant: fixture.instant)
        #expect(!fixture.submission.prepare(.init(command: other, expectedBasis: fixture.review.expectedBasis)))
        #expect(fixture.submission.pending == fixture.review)
    }

    @Test("Submit commits the held command once and a saved review accepts no new one")
    func submitSaves() async throws {
        let fixture = try await harness()
        fixture.submission.prepare(fixture.review)
        await fixture.submission.submit(at: fixture.instant)
        #expect(fixture.submission.saved)
        #expect(fixture.submission.failure == nil)
        #expect(!fixture.submission.isSubmitting)
        #expect(fixture.ledger.book?.journal.count == 1)
        await fixture.submission.submit(at: fixture.instant)
        #expect(await fixture.repository.commands.count == 1)
        #expect(!fixture.submission.prepare(fixture.review))
        #expect(await fixture.submission.reviewAgain() == false)
    }

    @Test("Submit without a held review does nothing")
    func submitWithoutReview() async throws {
        let fixture = try await harness()
        await fixture.submission.submit(at: fixture.instant)
        #expect(!fixture.submission.saved)
        #expect(await fixture.repository.commands.isEmpty)
    }

    @Test("A failed save keeps the review and shows the ledger failure")
    func submitFailure() async throws {
        let fixture = try await harness()
        await fixture.repository.rejectOriginalSave(true)
        fixture.submission.prepare(fixture.review)
        await fixture.submission.submit(at: fixture.instant)
        #expect(!fixture.submission.saved)
        #expect(fixture.submission.failure == .save)
        #expect(fixture.submission.pending == fixture.review)
        #expect(fixture.ledger.book?.journal.isEmpty == true)
    }

    @Test("Review again without a held review only clears the failure")
    func reviewAgainWithoutPending() async throws {
        let fixture = try await harness()
        #expect(await fixture.submission.reviewAgain())
        #expect(fixture.submission.failure == nil)
        #expect(fixture.submission.pending == nil)
    }

    @Test("Review again after a failed save discards the held review and allows a new one")
    func reviewAgainDiscards() async throws {
        let fixture = try await harness()
        await fixture.repository.rejectOriginalSave(true)
        fixture.submission.prepare(fixture.review)
        await fixture.submission.submit(at: fixture.instant)
        #expect(await fixture.submission.reviewAgain())
        #expect(fixture.submission.pending == nil)
        #expect(fixture.submission.failure == nil)
        #expect(!fixture.submission.saved)
        #expect(fixture.submission.prepare(fixture.review))
    }

    @Test("Review again finds that an unknown outcome was saved and then stops")
    func reviewAgainFindsSaved() async throws {
        let fixture = try await harness()
        await fixture.repository.setFailures(acknowledgement: true, read: true)
        fixture.submission.prepare(fixture.review)
        await fixture.submission.submit(at: fixture.instant)
        #expect(!fixture.submission.saved)
        #expect(fixture.submission.failure == .unknownOutcome)
        await fixture.repository.setFailures(acknowledgement: false, read: false)
        #expect(await fixture.submission.reviewAgain() == false)
        #expect(fixture.submission.saved)
        #expect(fixture.submission.failure == nil)
    }

    @Test("Review again stays blocked while the outcome is still unknown")
    func reviewAgainBlocked() async throws {
        let fixture = try await harness()
        await fixture.repository.setFailures(acknowledgement: true, read: true)
        fixture.submission.prepare(fixture.review)
        await fixture.submission.submit(at: fixture.instant)
        #expect(await fixture.submission.reviewAgain() == false)
        #expect(!fixture.submission.saved)
        #expect(fixture.submission.failure != nil)
        #expect(fixture.submission.pending == fixture.review)
        #expect(!fixture.submission.isSubmitting)
    }
}
