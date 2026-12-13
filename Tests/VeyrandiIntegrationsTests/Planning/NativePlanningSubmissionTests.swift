import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@MainActor
struct NativePlanningSubmissionTests {
    @Test("A failed budget save retains its original review until checked abandonment")
    func budgetFailureKeepsAcceptedCashAndOriginalIntent() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let original = try #require(fixture.session.book)
        let prepared = try fixture.budget()
        let submission = NativePlanningSubmission<NativeCashBudgetPrepared>(ledger: fixture.session)
        #expect(await submission.reviewAgain())
        #expect(submission.prepare(prepared))
        #expect(submission.prepare(prepared))
        #expect(!submission.prepare(try fixture.budget()))
        fixture.fault.enabled.withLock { $0 = true }
        await submission.submit(at: fixture.instant)
        #expect(!submission.saved && submission.failure == .save && submission.canClose)
        #expect(submission.pending == prepared)
        #expect(try await fixture.repository.read(spaceID: fixture.session.spaceID).ledger == original)
        #expect(await submission.reviewAgain())
        #expect(submission.pending == nil && submission.failure == nil)
        #expect(fixture.session.book == original)
    }

    @Test("An assignment retry saves one original allocation and does not create a cash movement")
    func assignmentRetryKeepsExactCashAndOneAllocation() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let owner = try fixture.budget()
        let budget = NativePlanningSubmission<NativeCashBudgetPrepared>(ledger: fixture.session)
        #expect(budget.prepare(owner))
        await budget.submit(at: fixture.instant)
        #expect(budget.saved && budget.failure == nil)
        #expect(!budget.prepare(owner))
        #expect(await budget.reviewAgain() == false)
        let before = try #require(fixture.session.book)
        let prepared = try fixture.assignment(owner)
        let submission = NativePlanningSubmission<NativeCashBudgetAssignmentPrepared>(ledger: fixture.session)
        #expect(await submission.reviewAgain())
        #expect(submission.prepare(prepared))
        #expect(!submission.prepare(try fixture.assignment(owner)))
        fixture.fault.enabled.withLock { $0 = true }
        await submission.submit(at: fixture.instant)
        #expect(!submission.saved && submission.failure == .save)
        #expect(submission.pending == prepared && submission.canClose)
        fixture.fault.enabled.withLock { $0 = false }
        await submission.submit(at: fixture.instant)
        #expect(submission.saved && submission.failure == nil)
        let accepted = try await fixture.repository.read(spaceID: fixture.session.spaceID).ledger
        #expect(accepted.planning.allocations == [prepared.review.allocation])
        #expect(accepted.events == before.events && accepted.openings == before.openings)
        #expect(await submission.reviewAgain() == false)
        await submission.submit(at: fixture.instant)
        #expect(try await fixture.repository.read(spaceID: fixture.session.spaceID).ledger == accepted)
    }

    @Test("A release retry saves one original funding use without changing accepted cash")
    func releaseRetryKeepsOneUseAndItsOriginalReview() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let owner = try fixture.budget()
        #expect(await fixture.session.commit(owner.command, expectedBasis: owner.expectedBasis, at: fixture.instant))
        let assignment = try fixture.assignment(owner)
        #expect(
            await fixture.session.commit(
                assignment.command, expectedBasis: assignment.expectedBasis, at: fixture.instant))
        let before = try #require(fixture.session.book)
        let prepared = try fixture.release(owner, assignment: assignment)
        let submission = NativePlanningSubmission<NativeCashBudgetUsePrepared>(ledger: fixture.session)
        #expect(await submission.reviewAgain())
        #expect(submission.prepare(prepared))
        #expect(!submission.prepare(try fixture.release(owner, assignment: assignment)))
        fixture.fault.enabled.withLock { $0 = true }
        await submission.submit(at: fixture.instant)
        #expect(!submission.saved && submission.pending == prepared && submission.failure == .save)
        fixture.fault.enabled.withLock { $0 = false }
        await submission.submit(at: fixture.instant)
        #expect(submission.saved && submission.failure == nil && submission.canClose)
        let accepted = try await fixture.repository.read(spaceID: fixture.session.spaceID).ledger
        #expect(accepted.planning.uses == [prepared.review.use])
        #expect(accepted.events == before.events && accepted.openings == before.openings)
        #expect(await submission.reviewAgain() == false)
        await submission.submit(at: fixture.instant)
        #expect(try await fixture.repository.read(spaceID: fixture.session.spaceID).ledger == accepted)
    }
}
