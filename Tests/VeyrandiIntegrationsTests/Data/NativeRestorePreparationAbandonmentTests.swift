import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

@MainActor
struct NativeRestorePreparationAbandonmentTests {
    @Test(arguments: [false, true])
    func failedRetentionCanAbandonExactCandidateWithoutTouchingAnotherIntent(lostAck: Bool) async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let current = try fixture.registry()
        let other = try await fixture.retain(current)
        let retention = try fixture.registry(observer: { stage in
            if stage == (lostAck ? .afterSaveBeforeAcknowledgement : .beforeSave) {
                throw RestoreRestartFault.beforeSave
            }
        })
        let store = ObservedRestorePreparationStore(retention: retention, abandonment: current)
        let session = try makeSession(fixture, registry: current, store: store)
        let file = try backupFile(fixture)
        await session.prepare(atURL: file, recoveryText: fixture.backup.recoveryCode.displayText, name: "Failed copy")
        let original = try #require(await store.original)
        let intent = try #require(await store.intent)
        #expect(session.hasOriginalPreparation && session.review == nil && session.failed)
        #expect(await session.discard())
        #expect(!session.hasOriginalPreparation && session.review == nil && session.intent == nil)
        #expect(!session.failed && !session.unknown && session.accepted == nil)
        let reopened = try fixture.registry()
        #expect(try await reopened.pendingRestores() == [other])
        #expect(try await reopened.read() == fixture.review.registry)
        await #expect(throws: DomainValidationError.conflict) { try await reopened.retain(intent, review: original) }
        await #expect(throws: DomainValidationError.conflict) { try await reopened.restore(original, at: Date()) }
        #expect(try Data(contentsOf: file) == fixture.backup.bytes)
    }

    @Test func exactAbsentIntentReceivesDurableCancellationWithoutRestore() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let registry = try fixture.registry()
        #expect(try await registry.pendingRestores().isEmpty)
        #expect(try await registry.abandonRestore(fixture.review, expected: fixture.review.registry.basis) == nil)
        let reopened = try fixture.registry()
        #expect(try await reopened.pendingRestores().isEmpty)
        #expect(try await reopened.read() == fixture.review.registry)
        await #expect(throws: DomainValidationError.conflict) { try await fixture.retain(reopened) }
        await #expect(throws: DomainValidationError.conflict) { try await reopened.restore(fixture.review, at: Date()) }
    }

    @Test func blockedAbandonmentPreservesOriginalCandidateUntilCheckedRetry() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let current = try fixture.registry()
        let retention = try fixture.registry(observer: { stage in
            if stage == .beforeSave { throw RestoreRestartFault.beforeSave }
        })
        let store = ObservedRestorePreparationStore(retention: retention, abandonment: current)
        let session = try makeSession(fixture, registry: current, store: store)
        let file = try backupFile(fixture)
        await session.prepare(atURL: file, recoveryText: fixture.backup.recoveryCode.displayText, name: "Original copy")
        let original = try #require(await store.original)
        await store.setAbandonment(try fixture.registry(allowsSave: false))
        #expect(!(await session.discard()))
        #expect(session.hasOriginalPreparation && session.failed && session.accepted == nil)
        await session.prepare(
            atURL: URL(fileURLWithPath: "/NotTheOriginal.backup"),
            recoveryText: fixture.backup.recoveryCode.displayText, name: "Different name")
        #expect(await store.original == original)
        #expect(session.hasOriginalPreparation)
        await store.setAbandonment(current)
        #expect(await session.discard())
        #expect(!session.hasOriginalPreparation)
        #expect(try await current.read() == original.registry)
    }

    @Test func originalAcceptedReceiptReconcilesSavedAfterRetentionAcknowledgementFailure() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let current = try fixture.registry()
        let retention = try fixture.registry(observer: { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw RestoreRestartFault.lostAcknowledgement }
        })
        let store = ObservedRestorePreparationStore(retention: retention, abandonment: current)
        let session = try makeSession(fixture, registry: current, store: store)
        await session.prepare(
            atURL: try backupFile(fixture), recoveryText: fixture.backup.recoveryCode.displayText,
            name: "Original accepted copy")
        let original = try #require(await store.original), intent = try #require(await store.intent)
        let accepted = try await current.executeRetained(original, intent: intent, at: Date())
        #expect(!(await session.discard()))
        #expect(session.accepted == accepted)
        #expect(!session.failed && !session.unknown)
        #expect(try await current.lookup(operationID: original.operationID) == .accepted(accepted.receipt))
        #expect(try await current.read() == accepted.registry)
    }

    @Test(arguments: [false, true])
    func differentCanonicalReviewCannotAbandonPendingOrAcceptedOriginal(accepted: Bool) async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let registry = try fixture.registry()
        let intent = try await fixture.retain(registry)
        if accepted { _ = try await registry.executeRetained(fixture.review, intent: intent, at: Date()) }
        let current = try await registry.read()
        let destinations = try fixture.review.destinations.map { value in
            NativeLocalRestoreDestination(
                sourceSpaceID: value.sourceSpaceID,
                book: try .init(
                    spaceID: value.book.spaceID, storeID: value.book.storeID,
                    name: "Changed canonical name", location: value.book.location))
        }
        let changed = try NativeReviewedLocalRestore(
            operationID: fixture.review.operationID, archive: fixture.review.archive,
            registry: fixture.review.registry, authority: fixture.review.authority, destinations: destinations)
        await #expect(throws: DomainValidationError.conflict) {
            try await registry.inspectRestorePreparation(changed, expected: current.basis)
        }
        await #expect(throws: DomainValidationError.conflict) {
            try await registry.abandonRestore(changed, expected: current.basis)
        }
        #expect(try await registry.read() == current)
        #expect(try await registry.pendingRestores() == (accepted ? [] : [intent]))
    }

    @Test(arguments: ["registry-store", "principal", "source-store", "access", "future-generation", "false-empty"])
    func forgedOriginalAuthorityCannotCreateCancellationMarker(kind: String) async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let registry = try fixture.registry(), current = try await registry.read()
        let old = fixture.source.basis
        let principal: EntityID<LocalIdentity> = kind == "principal" ? .init() : old.principal
        let source = try CalculationReadBasis(
            spaceID: old.spaceID, principal: principal,
            storeID: kind == "source-store" ? UUID() : old.storeID,
            storeGeneration: kind == "future-generation" ? old.storeGeneration.advanced() : old.storeGeneration,
            accessRevision: kind == "access" ? .init(spaceID: old.spaceID, generation: .init(1)) : old.accessRevision)
        let books = try current.books.map { book in
            try NativeLocalBook(
                spaceID: book.spaceID, storeID: source.storeID,
                name: book.name, location: book.location)
        }
        let basis = NativeLocalRegistryBasis(
            storeID: kind == "registry-store" ? UUID() : current.basis.storeID,
            principal: principal, revision: current.basis.revision)
        let fakeRead = try NativeLocalRegistryRead(
            basis: basis, books: kind == "false-empty" ? [] : books,
            selectedSpaceID: kind == "false-empty" ? nil : old.spaceID)
        let fake = try NativeReviewedLocalRestore(
            operationID: fixture.review.operationID, archive: fixture.review.archive, registry: fakeRead,
            authority: kind == "false-empty" ? .emptyRegistry(basis) : .selectedBook(source),
            destinations: fixture.review.destinations)
        await #expect(throws: DomainValidationError.conflict) {
            try await registry.inspectRestorePreparation(fake, expected: current.basis)
        }
        await #expect(throws: DomainValidationError.conflict) {
            try await registry.abandonRestore(fake, expected: current.basis)
        }
        #expect(try await registry.pendingRestores().isEmpty)
        #expect(try await registry.read() == current)
        _ = try await fixture.retain(registry)
    }

    @Test func anotherPendingRestoreCannotReplaceAnUnpublishedOriginalCandidate() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let current = try fixture.registry()
        let other = try await fixture.retain(current)
        let retention = try fixture.registry(observer: { stage in
            if stage == .beforeSave { throw RestoreRestartFault.beforeSave }
        })
        let store = ObservedRestorePreparationStore(retention: retention, abandonment: current)
        let session = try makeSession(fixture, registry: current, store: store)
        await session.prepare(
            atURL: try backupFile(fixture), recoveryText: fixture.backup.recoveryCode.displayText,
            name: "Original failed preparation")
        let original = try #require(await store.original)
        await session.resume(
            operationID: other.identity.operationID, recoveryText: fixture.backup.recoveryCode.displayText)
        #expect(session.hasOriginalPreparation)
        #expect(session.review == nil && session.intent == nil)
        #expect(await store.original == original)
        #expect(try await current.pendingRestores() == [other])
    }

    @Test func retainedOriginalCanResumeAfterLostAcknowledgementWithoutNewCipherOrReview() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let current = try fixture.registry()
        let retention = try fixture.registry(observer: { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw RestoreRestartFault.lostAcknowledgement }
        })
        let store = ObservedRestorePreparationStore(retention: retention, abandonment: current)
        let session = try makeSession(fixture, registry: current, store: store)
        await session.prepare(
            atURL: try backupFile(fixture), recoveryText: fixture.backup.recoveryCode.displayText,
            name: "Original pending copy")
        let original = try #require(await store.original), intent = try #require(await store.intent)
        #expect(session.canResume(operationID: original.operationID))
        await session.resume(operationID: original.operationID, recoveryText: fixture.backup.recoveryCode.displayText)
        #expect(session.review == original && session.intent == intent)
        #expect(!session.hasOriginalPreparation && !session.failed)
        #expect(try await current.pendingRestores() == [intent])
        #expect(try await current.read() == original.registry)
    }

}

extension NativeRestorePreparationAbandonmentTests {
    @Test func checkedPreparationLookupDistinguishesAbsentPendingAndCancelled() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let registry = try fixture.registry(), basis = fixture.review.registry.basis
        #expect(try await registry.inspectRestorePreparation(fixture.review, expected: basis) == .absent)
        let intent = try await fixture.retain(registry)
        #expect(try await registry.inspectRestorePreparation(fixture.review, expected: basis) == .pending(intent))
        _ = try await registry.abandonRestore(fixture.review, expected: basis)
        let reopened = try fixture.registry()
        #expect(try await reopened.inspectRestorePreparation(fixture.review, expected: basis) == .cancelled)
        #expect(try await reopened.pendingRestore(operationID: fixture.review.operationID) == nil)
    }

    @Test func checkedPreparationLookupReconcilesAcceptedOriginal() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let registry = try fixture.registry(), intent = try await fixture.retain(registry)
        let accepted = try await registry.executeRetained(fixture.review, intent: intent, at: Date())
        #expect(
            try await registry.inspectRestorePreparation(
                fixture.review, expected: accepted.registry.basis) == .accepted(accepted.receipt))
        #expect(try await registry.read() == accepted.registry)
    }

    @Test(arguments: [false, true])
    func preparationRetryKeepsOriginalReviewAndSavedCipher(lostAck: Bool) async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let current = try fixture.registry()
        let retention = try fixture.registry(observer: { stage in
            if stage == (lostAck ? .afterSaveBeforeAcknowledgement : .beforeSave) {
                throw RestoreRestartFault.lostAcknowledgement
            }
        })
        let store = ObservedRestorePreparationStore(retention: retention, abandonment: current)
        let session = try makeSession(fixture, registry: current, store: store)
        let file = try backupFile(fixture)
        await session.prepare(atURL: file, recoveryText: fixture.backup.recoveryCode.displayText, name: "Original copy")
        let original = try #require(await store.original), firstIntent = try #require(await store.intent)
        await store.setRetention(current)
        await session.prepare(atURL: file, recoveryText: fixture.backup.recoveryCode.displayText, name: "Changed copy")
        #expect(session.review == original && session.intent != nil && !session.failed)
        #expect(!session.hasOriginalPreparation)
        if lostAck { #expect(session.intent == firstIntent) }
        let retained = try #require(session.intent)
        #expect(try await current.pendingRestores() == [retained])
        #expect(try await current.read() == original.registry)
        let reopened = try fixture.registry()
        let restarted = try makeSession(
            fixture, registry: reopened,
            store: ObservedRestorePreparationStore(retention: reopened, abandonment: reopened))
        await restarted.load()
        await restarted.resume(operationID: original.operationID, recoveryText: fixture.backup.recoveryCode.displayText)
        #expect(restarted.review == original && restarted.intent == retained && !restarted.failed)
        #expect(try await reopened.read() == original.registry)
    }

}
