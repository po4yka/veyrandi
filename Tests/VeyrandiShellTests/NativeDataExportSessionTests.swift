import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@MainActor
struct NativeDataExportSessionTests {
    @Test func relaunchResumesOriginalBytesAndUncertainAttemptWithoutRecapture() async throws {
        let fixture = try ExportPresentationFixture()
        let first = fixture.session()
        await first.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        let original = try #require(first.delivery?.prepared)
        await first.approveJSON()
        let attempt = try #require(await first.begin())
        let reopened = fixture.session()
        await reopened.load()
        #expect(reopened.pending.map { $0.prepared.id } == [original.id])
        await reopened.resume(artifactID: original.id)
        #expect(reopened.delivery?.state == .unknown)
        #expect(reopened.delivery?.prepared == original)
        #expect(await fixture.captureCalls.read() == 1)
        #expect(await reopened.finish(attempt, outcome: .complete))
        #expect(reopened.delivery?.state == .completed)
    }
    @Test func aCancelledExportCanBeDiscardedAndDoesNotReturn() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        let original = try #require(session.delivery?.prepared)
        await session.approveJSON()
        let attempt = try #require(await session.begin())
        await session.discard(artifactID: original.id)
        #expect(session.delivery?.state == .delivering, "A file that the system saves now is not deleted")
        #expect(await session.finish(attempt, outcome: .cancelled))
        await session.discard(artifactID: original.id)
        #expect(session.delivery == nil && session.pending.isEmpty && !session.failed)
        let reopened = fixture.session()
        await reopened.load()
        #expect(reopened.pending.isEmpty)
        await reopened.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        #expect(reopened.delivery?.state == .awaitingReview)
    }

    @Test func lateCancelOfTheOriginalAttemptAfterARetainedCheckSettlesAsCancelled() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        await session.approveJSON()
        let attempt = try #require(await session.begin())
        await session.checkRetainedOriginal()
        #expect(session.delivery?.state == .unknown)
        #expect(await session.finish(attempt, outcome: .cancelled))
        #expect(session.delivery?.state == .cancelled)
    }
    @Test(arguments: [true, false]) func failedInitialRetentionChecksOriginalBeforeRetry(afterSave: Bool) async throws {
        let fixture = try ExportPresentationFixture()
        await fixture.deliveryStore.failNextSave(afterSave: afterSave)
        let session = fixture.session()
        await session.prepare(format: .protectedBackup, spaceIDs: [fixture.book.spaceID])
        #expect(session.retentionPending && session.delivery == nil)
        await session.checkOriginalRetention()
        if !afterSave { await session.retryOriginalRetention() }
        let original = try #require(session.delivery?.prepared)
        #expect(!session.retentionPending && session.delivery?.state == .awaitingReview)
        #expect(try await fixture.deliveryStore.read(artifactID: original.id)?.prepared == original)
        #expect(await fixture.captureCalls.read() == 1)
    }

    @Test func unavailableOriginalLookupCannotBecomeAnAbsenceForRetentionRetry() async throws {
        let fixture = try ExportPresentationFixture()
        await fixture.deliveryStore.failNextSave(afterSave: false)
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        #expect(session.retentionPending)
        await fixture.deliveryStore.configureReadFailure()
        await session.retryOriginalRetention()
        #expect(await fixture.deliveryStore.saves == 1)
        #expect(session.retentionPending && session.delivery == nil)
        #expect(await fixture.captureCalls.read() == 1)
    }
    @Test func backupReviewFixesScopeBeforeDisclosureAndDoesNotStartDelivery() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await session.load()
        #expect(session.books == [fixture.book])
        await session.prepare(format: .protectedBackup, spaceIDs: [fixture.book.spaceID])
        let review = try #require(session.delivery)
        #expect(review.state == .awaitingReview)
        #expect(review.prepared.archive.books.map { $0.source.basis.spaceID } == [fixture.book.spaceID])
        #expect(await fixture.captureCalls.read() == 1)
        #expect(await fixture.repository.commits == 0)
    }
    @Test func originalArtifactRetryAllowsNewGenerationButRejectsPriorAttemptCallback() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        let original = try #require(session.delivery?.prepared)
        await session.approveJSON()
        try await fixture.repository.advanceGeneration()
        let first = try #require(await session.begin())
        #expect(first.bytes == original.payload.bytes)
        #expect(await session.finish(first, outcome: .unknown))
        try await fixture.repository.advanceGeneration()
        let second = try #require(await session.begin())
        #expect(first.artifactID == second.artifactID && first.id != second.id)
        #expect(second.bytes == original.payload.bytes)
        #expect(await session.finish(first, outcome: .complete) == false)
        #expect(session.delivery?.state == .delivering)
        #expect(await session.finish(second, outcome: .cancelled))
        #expect(session.delivery?.prepared == original)
        #expect(await fixture.captureCalls.read() == 1)
        #expect(await fixture.repository.commits == 0)
    }

    @Test func roleChangeBlocksAnAlreadyApprovedExport() async throws {
        let fixture = try ExportPresentationFixture()
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        let original = try #require(session.delivery?.prepared)
        await session.approveJSON()
        try fixture.access.save(.init(spaceID: fixture.book.spaceID, role: .editor, issuedAt: Date()))
        #expect(await session.begin() == nil)
        #expect(session.failed)
        #expect(session.delivery?.state == .ready && session.delivery?.prepared == original)
    }

    @Test func changedAccessBlocksDisclosureWithoutReplacingOriginalArtifact() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        let original = try #require(session.delivery?.prepared)
        await session.approveJSON()
        try await fixture.repository.changeAccess()
        #expect(await session.begin() == nil)
        #expect(session.failed)
        #expect(session.delivery?.state == .ready && session.delivery?.prepared == original)
        #expect(await fixture.captureCalls.read() == 1)
    }

    @Test func lockingDuringAwaitedReadCannotOpenTheSystemExporter() async throws {
        let fixture = try ExportPresentationFixture()
        let gate = ExportPresentationGate()
        let session = fixture.session(mayDisclose: { gate.permitted })
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        let original = try #require(session.delivery?.prepared)
        await session.approveJSON()
        await fixture.repository.onNextRead { await MainActor.run { gate.permitted = false } }
        #expect(await session.begin() == nil)
        #expect(session.failed)
        #expect(session.delivery?.state == .ready && session.delivery?.prepared == original)
    }

    @Test func platformSuccessRequiresOriginalByteVerificationBeforeCompleted() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        await session.approveJSON()
        let attempt = try #require(await session.begin())
        #expect(await session.finish(attempt, destination: URL(filePath: "/synthetic/local/veyrandi.json")))
        #expect(session.delivery?.state == .completed)
    }

    @Test(arguments: [NativeDataDeliveryVerification.mismatch, .unavailable, .oversized])
    func unverifiedPlatformSaveRetainsOriginalUnknown(result: NativeDataDeliveryVerification) async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session(verification: ExportControlledVerification(result: result))
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        let original = try #require(session.delivery?.prepared)
        await session.approveJSON()
        let attempt = try #require(await session.begin())
        #expect(await session.finish(attempt, destination: URL(filePath: "/synthetic/local/veyrandi.json")))
        #expect(session.delivery?.state == .unknown)
        #expect(session.delivery?.prepared == original)
        #expect(session.platformSaveReported)
        #expect(session.byteVerification == result)
    }

    @Test func protectionAfterPlatformSaveRetainsUnknownOriginal() async throws {
        let fixture = try ExportPresentationFixture()
        let gate = ExportPresentationGate()
        let session = fixture.session(mayDisclose: { gate.permitted })
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        let original = try #require(session.delivery?.prepared)
        await session.approveJSON()
        let attempt = try #require(await session.begin())
        gate.permitted = false
        #expect(await session.finish(attempt, destination: URL(filePath: "/synthetic/local/veyrandi.json")))
        #expect(session.delivery?.state == .unknown)
        #expect(session.delivery?.prepared == original)
        #expect(session.platformSaveReported && session.byteVerification == .unavailable)
    }

}

@MainActor private final class ExportPresentationGate { var permitted = true }
