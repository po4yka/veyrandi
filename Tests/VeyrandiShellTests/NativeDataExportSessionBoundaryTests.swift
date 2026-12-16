import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@MainActor
@Suite("Export boundaries: locks, changed scope, cancellation, and the reviewed original")
struct NativeDataExportSessionBoundaryTests {
    @Test func failureExplanationFollowsTheDeliveryStage() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        #expect(session.canDisclose)
        #expect(session.failureExplanationKey == "The file could not be prepared. Your records are kept.")
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        #expect(session.failureExplanationKey == "Export is blocked. Check access and unlock the app.")
        await session.approveJSON()
        _ = try #require(await session.begin())
        #expect(
            session.failureExplanationKey == "File delivery is not confirmed. Check the original file before retrying.")
    }

    @Test(
        "A refused backup says why, and a new attempt clears the reason",
        arguments: [
            (
                NativeBackupProtectionError.tooLarge as any Error & Sendable,
                "This file is too large. Choose fewer spaces or remove attachments."
            ),
            (
                NativeDataOperationalProtectionError.tooLarge as any Error & Sendable,
                "This file is too large. Choose fewer spaces or remove attachments."
            ),
            (
                NativeAttachmentFailure.damaged as any Error & Sendable,
                "An attachment is damaged. Remove it from its record, then try again."
            ),
        ])
    func refusedPreparationExplainsItself(failure: any Error & Sendable, key: String) async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session(captureFailure: failure)
        await session.prepare(format: .protectedBackup, spaceIDs: [fixture.book.spaceID])
        #expect(session.failed && session.delivery == nil)
        #expect(session.failureExplanationKey == key)
    }

    @Test func aLockedAppNeitherListsBooksNorCaptures() async throws {
        let fixture = try ExportPresentationFixture()
        let gate = ExportBoundaryGate()
        gate.permitted = false
        let session = fixture.session(mayDisclose: { gate.permitted })
        #expect(!session.canDisclose)
        await session.load()
        #expect(session.books.isEmpty && !session.failed)
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        #expect(session.delivery == nil && !session.retentionPending)
        #expect(await fixture.captureCalls.read() == 0)
    }

    @Test func aLockDuringTheListReadPublishesNoBooks() async throws {
        let fixture = try ExportPresentationFixture()
        let gate = ExportBoundaryGate()
        let deliveries = ExportBoundaryDeliveries(base: fixture.deliveryStore)
        let session = exportSession(fixture, deliveries: deliveries, mayDisclose: { gate.permitted })
        await deliveries.onNextPending { gate.permitted = false }
        await session.load()
        #expect(session.failed)
        #expect(session.books.isEmpty && session.selectedSpaceID == nil)
    }

    @Test func clearingAReviewReloadsAndAllowsAFreshCapture() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        let first = try #require(session.delivery?.prepared)
        await session.clearReview()
        #expect(session.delivery == nil && !session.failed)
        #expect(session.books == [fixture.book])
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        #expect(session.delivery?.prepared.id != first.id)
        #expect(await fixture.captureCalls.read() == 2)
        await session.approveJSON()
        _ = try #require(await session.begin())
        await session.clearReview()
        #expect(session.delivery?.state == .delivering)
    }
}

extension NativeDataExportSessionBoundaryTests {
    @Test func aCaptureOfOtherBooksIsNotRetained() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [SpaceID()])
        #expect(session.failed && session.delivery == nil && !session.retentionPending)
        #expect(await fixture.deliveryStore.saves == 0)
    }

    @Test func aBookThatLeftTheRegistryCannotBeDisclosed() async throws {
        let fixture = try ExportPresentationFixture()
        let current = await fixture.registry.read()
        await fixture.registry.publish(try .init(basis: current.basis, books: [], selectedSpaceID: nil))
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        #expect(session.failed && session.delivery == nil)
        #expect(await fixture.deliveryStore.saves == 0)
    }

    @Test func aSourceForAnotherBookCannotBeDisclosed() async throws {
        let fixture = try ExportPresentationFixture()
        let session = exportSession(fixture, deliveries: fixture.deliveryStore, sourceSpace: SpaceID())
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        #expect(session.failed && session.delivery == nil)
        #expect(await fixture.deliveryStore.saves == 0)
    }

    @Test func aRegistryChangeDuringTheSourceReadCannotBeDisclosed() async throws {
        let fixture = try ExportPresentationFixture()
        let registry = fixture.registry
        let session = fixture.session()
        await fixture.repository.onNextRead { try? await registry.advanceRevision() }
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        #expect(session.failed && session.delivery == nil)
        #expect(await fixture.deliveryStore.saves == 0)
    }

    @Test func cancellingDuringPreparationRetainsNothingAndIsNotAFailure() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await fixture.repository.onNextRead { await MainActor.run { session.cancelPreparation() } }
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        #expect(!session.failed && session.delivery == nil && !session.retentionPending)
        #expect(await fixture.deliveryStore.saves == 0)
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        #expect(session.delivery?.state == .awaitingReview)
    }
}

extension NativeDataExportSessionBoundaryTests {
    @Test func aProtectedBackupOpensOnlyWithItsOwnRecoveryCode() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await session.approveJSON()
        #expect(!session.failed && session.delivery == nil)
        await session.prepare(format: .protectedBackup, spaceIDs: [fixture.book.spaceID])
        await session.approveJSON()
        #expect(session.failed && session.delivery?.state == .awaitingReview)
        await session.confirmRecoveryCode(try .init(keyMaterial: Data(repeating: 8, count: 32)))
        #expect(session.failed && session.delivery?.state == .awaitingReview)
        await session.confirmRecoveryCode(try .init(keyMaterial: Data(repeating: 7, count: 32)))
        #expect(!session.failed && session.delivery?.state == .ready)
        #expect(await session.begin() != nil)
    }

    @Test func aReadableExportHasNoRecoveryCodeToConfirm() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        await session.confirmRecoveryCode(try .init(keyMaterial: Data(repeating: 7, count: 32)))
        #expect(session.failed && session.delivery?.state == .awaitingReview)
    }

    @Test func aLockOrAChangedRegistryBeforeDeliveryKeepsTheReadyOriginal() async throws {
        let fixture = try ExportPresentationFixture()
        let gate = ExportBoundaryGate()
        let session = fixture.session(mayDisclose: { gate.permitted })
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        let original = try #require(session.delivery?.prepared)
        await session.approveJSON()
        gate.permitted = false
        #expect(await session.begin() == nil)
        #expect(session.failed && session.delivery?.state == .ready)
        gate.permitted = true
        try await fixture.registry.advanceRevision()
        #expect(await session.begin() == nil)
        #expect(session.failed && session.delivery?.state == .ready && session.delivery?.prepared == original)
    }

    @Test func cancellingWhileDeliveryIsCheckedStartsNoAttempt() async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        await session.approveJSON()
        await fixture.repository.onNextRead { await MainActor.run { session.cancelPreparation() } }
        #expect(await session.begin() == nil)
        #expect(session.delivery?.state == .ready)
    }

    @Test func revokingExportDuringDeliveryWithholdsTheFileAndCancelsTheAttempt() async throws {
        let fixture = try ExportPresentationFixture()
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        let access = fixture.access, space = fixture.book.spaceID
        try access.save(.init(spaceID: space, role: .owner, issuedAt: Date()))
        let deliveries = ExportBoundaryDeliveries(base: fixture.deliveryStore)
        let session = exportSession(fixture, deliveries: deliveries)
        await session.prepare(format: .recordCSV, spaceIDs: [space])
        let original = try #require(session.delivery?.prepared)
        await session.approveJSON()
        await deliveries.onNextSave {
            try access.save(.init(spaceID: space, role: .editor, issuedAt: Date()))
        }
        #expect(await session.begin() == nil)
        #expect(session.failed && session.delivery?.state == .cancelled)
        #expect(try await fixture.deliveryStore.read(artifactID: original.id)?.state == .cancelled)
        try access.save(.init(spaceID: space, role: .owner, issuedAt: Date()))
        let retry = try #require(await session.begin())
        #expect(retry.artifactID == original.id && retry.bytes == original.payload.bytes)
    }

    @Test func aCancelledExportCanBeKeptWhileAnotherBookIsDeliveredWithoutRestoringAccess() async throws {
        let fixture = try ExportPresentationFixture()
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        let registry = await fixture.registry.read()
        let other = try ExportPresentationFixture(owner: registry.basis.principal)
        let first = fixture.book.spaceID, second = other.book.spaceID
        await fixture.registry.publish(
            try .init(basis: registry.basis, books: [fixture.book, other.book], selectedSpaceID: first))
        let access = fixture.access
        try access.save(.init(spaceID: first, role: .owner, issuedAt: Date()))
        try access.save(.init(spaceID: second, role: .owner, issuedAt: Date()))
        let deliveries = ExportBoundaryDeliveries(base: fixture.deliveryStore)
        let session = exportSession(fixture, deliveries: deliveries, other: other)
        await session.prepare(format: .recordCSV, spaceIDs: [first])
        let original = try #require(session.delivery?.prepared)
        await session.approveJSON()
        await deliveries.onNextSave {
            try access.save(.init(spaceID: first, role: .editor, issuedAt: Date()))
        }
        #expect(await session.begin() == nil)
        #expect(session.delivery?.state == .cancelled)
        await session.clearReview()
        #expect(session.delivery == nil && !session.failed)
        await session.resume(artifactID: original.id)
        #expect(session.failed && session.delivery == nil)
        await session.prepare(format: .json, spaceIDs: [second])
        let next = try #require(session.delivery?.prepared)
        #expect(next.id != original.id && next.archive.books.map { $0.source.basis.spaceID } == [second])
        await session.approveJSON()
        let attempt = try #require(await session.begin())
        #expect(attempt.artifactID == next.id)
        let released = try NativeDataArchiveEncoder().decode(attempt.bytes)
        #expect(released.books.map { $0.source.basis.spaceID } == [second])
        #expect(await session.finish(attempt, outcome: .complete))
        let retained = try #require(try await deliveries.read(artifactID: original.id))
        #expect(retained.prepared == original && retained.state == .cancelled)
    }

    @Test func aLockWhileTheAttemptStartsRecordsItAsCancelled() async throws {
        let fixture = try ExportPresentationFixture()
        let gate = ExportBoundaryGate()
        let deliveries = ExportBoundaryDeliveries(base: fixture.deliveryStore)
        let session = exportSession(fixture, deliveries: deliveries, mayDisclose: { gate.permitted })
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        let original = try #require(session.delivery?.prepared)
        await session.approveJSON()
        await deliveries.onNextSave { gate.permitted = false }
        #expect(await session.begin() == nil)
        #expect(session.delivery?.state == .cancelled && session.delivery?.prepared == original)
        gate.permitted = true
        let retry = try #require(await session.begin())
        #expect(retry.artifactID == original.id && session.delivery?.state == .delivering)
    }
}

extension NativeDataExportSessionBoundaryTests {
    @Test func anAttemptOfAnotherArtifactCannotFinishThisDelivery() async throws {
        let fixture = try ExportPresentationFixture()
        let first = fixture.session()
        await first.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        await first.approveJSON()
        let foreign = try #require(await first.begin())
        let second = fixture.session()
        await second.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        await second.approveJSON()
        #expect(await second.finish(foreign, destination: URL(filePath: "/synthetic/local/veyrandi.json")) == false)
        #expect(await second.finish(foreign, outcome: .complete) == false)
        #expect(second.delivery?.state == .ready && !second.platformSaveReported)
    }

    @Test func anUnreadableSavedFileIsAnUnknownOutcome() async throws {
        let fixture = try ExportPresentationFixture()
        let session = exportSession(
            fixture, deliveries: fixture.deliveryStore, verification: ExportBoundaryUnreadableVerification())
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        await session.approveJSON()
        let attempt = try #require(await session.begin())
        #expect(await session.finish(attempt, destination: URL(filePath: "/synthetic/local/veyrandi.json")))
        #expect(session.delivery?.state == .unknown)
        #expect(session.platformSaveReported && session.byteVerification == .unavailable)
    }

    @Test func aLockDuringByteVerificationDiscardsTheMatch() async throws {
        let fixture = try ExportPresentationFixture()
        let lock = ExportBoundaryLock()
        let session = exportSession(
            fixture, deliveries: fixture.deliveryStore, verification: ExportBoundaryLockingVerification(lock: lock),
            mayDisclose: { !lock.isLocked })
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        await session.approveJSON()
        let attempt = try #require(await session.begin())
        #expect(await session.finish(attempt, destination: URL(filePath: "/synthetic/local/veyrandi.json")))
        #expect(session.delivery?.state == .unknown)
        #expect(session.byteVerification == .unavailable)
    }

    private func exportSession(
        _ fixture: ExportPresentationFixture, deliveries: any NativeDeferredDataDeliveryStore,
        verification: any NativeDataDeliveryVerifying = ExportControlledVerification(), sourceSpace: SpaceID? = nil,
        mayDisclose: @escaping @MainActor () -> Bool = { true }, other: ExportPresentationFixture? = nil
    ) -> NativeDataExportSession {
        let source = fixture.source(spaceID: sourceSpace), otherSource = other?.source()
        let archive = fixture.archive, calls = fixture.captureCalls
        return .init(
            registry: fixture.registry, access: fixture.access,
            source: { id in
                if let otherSource, otherSource.spaceID == id { return otherSource }
                return source
            },
            services: .init(
                preparation: .init(
                    encoder: NativeDataArchiveEncoder(), protection: ExportControlledProtection(),
                    recordCSV: NativeRecordCSVEncoder()),
                verification: verification, deliveryStore: deliveries),
            capture: { ids, _, _ in
                await calls.increment()
                if let other, ids == [other.book.spaceID] { return other.archive }
                return archive
            }, now: Date.init, mayDisclose: mayDisclose)
    }
}

@MainActor private final class ExportBoundaryGate { var permitted = true }

private final class ExportBoundaryLock: Sendable {
    private let locked = Mutex(false)
    var isLocked: Bool { locked.withLock { $0 } }
    func lock() { locked.withLock { $0 = true } }
}

private enum ExportBoundaryFailure: Error { case unreadable }

private struct ExportBoundaryUnreadableVerification: NativeDataDeliveryVerifying {
    func verify(bytes: Data, atURL url: URL) throws -> NativeDataDeliveryVerification {
        throw ExportBoundaryFailure.unreadable
    }
}

private struct ExportBoundaryLockingVerification: NativeDataDeliveryVerifying {
    let lock: ExportBoundaryLock
    func verify(bytes: Data, atURL url: URL) -> NativeDataDeliveryVerification {
        lock.lock()
        return .matches
    }
}

private actor ExportBoundaryDeliveries: NativeDeferredDataDeliveryStore {
    private let base: ExportPresentationDeliveryStore
    private var beforePending: (@MainActor @Sendable () -> Void)?
    private var afterSave: (@MainActor @Sendable () throws -> Void)?
    init(base: ExportPresentationDeliveryStore) { self.base = base }
    func onNextPending(_ action: @escaping @MainActor @Sendable () -> Void) { beforePending = action }
    func onNextSave(_ action: @escaping @MainActor @Sendable () throws -> Void) { afterSave = action }
    func read(artifactID: UUID) async throws -> NativeDeferredDataDelivery? {
        try await base.read(artifactID: artifactID)
    }
    func discard(artifactID: UUID) async throws { try await base.discard(artifactID: artifactID) }
    func pending() async throws -> [NativeDeferredDataDelivery] {
        if let action = beforePending { beforePending = nil; await action() }
        return await base.pending()
    }
    func save(
        _ value: NativeDeferredDataDelivery, expectedRevision: Revision?
    ) async throws -> NativeDeferredDataDelivery {
        let saved = try await base.save(value, expectedRevision: expectedRevision)
        if let action = afterSave { afterSave = nil; try await action() }
        return saved
    }
}
