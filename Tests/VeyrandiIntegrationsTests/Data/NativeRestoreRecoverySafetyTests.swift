import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeRestoreRecoverySafetyTests {
    @Test("Failed retention, read-only persistence, wrong codes and changed intent cannot publish or rebind")
    func failedInputsDoNotDispatchOrReplaceOriginal() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let failed = try fixture.registry(observer: { stage in
            if stage == .beforeSave { throw RestoreRestartFault.beforeSave }
        })
        await #expect(throws: RestoreRestartFault.beforeSave) { try await fixture.retain(failed) }
        let registry = try fixture.registry()
        #expect(try await registry.pendingRestores().isEmpty)
        let readonly = try fixture.registry(allowsSave: false)
        await #expect(throws: (any Error).self) { try await fixture.retain(readonly) }
        #expect(try await registry.pendingRestores().isEmpty)
        let intent = try await fixture.retain(registry)
        let otherCode = try NativeBackupRecoveryCode(keyMaterial: Data(repeating: 5, count: 32))
        await #expect(throws: NativeBackupProtectionError.failedAuthentication) {
            try await fixture.service(registry).recover(
                operationID: fixture.review.operationID, recoveryCode: otherCode)
        }
        let altered = try NativeProtectedLocalRestore(
            identity: intent.identity, registryBasis: intent.registryBasis, sourceSpaceID: intent.sourceSpaceID,
            canonicalDigest: intent.canonicalDigest, backupCiphertext: Data("Changed ciphertext".utf8),
            protectedContext: intent.protectedContext)
        await #expect(throws: DomainValidationError.conflict) {
            try await registry.retain(altered, review: fixture.review)
        }
        #expect(try await registry.pendingRestores() == [intent])
        #expect(try await registry.read() == fixture.review.registry)
        for suffix in ["", "-wal", "-shm"] {
            let url = fixture.disk.root.appending(path: "restore-intents.sqlite" + suffix)
            if FileManager.default.fileExists(atPath: url.path) {
                let bytes = try Data(contentsOf: url)
                #expect(bytes.range(of: Data("Protected destination 92387".utf8)) == nil)
                #expect(bytes.range(of: Data(fixture.backup.recoveryCode.displayText.utf8)) == nil)
            }
        }
    }

    @Test("Unknown retention and acceptance reconcile exact original identities after restart")
    func lostAcknowledgementPreservesOriginalCipherAndReceipt() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let unknown = try fixture.registry(observer: { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw RestoreRestartFault.lostAcknowledgement }
        })
        await #expect(throws: RestoreRestartFault.lostAcknowledgement) { try await fixture.retain(unknown) }
        let reopened = try fixture.registry()
        let original = try #require(try await reopened.pendingRestore(operationID: fixture.review.operationID))
        let resumed = try await fixture.service(reopened).recover(
            operationID: fixture.review.operationID, recoveryCode: fixture.backup.recoveryCode)
        #expect(resumed.review == fixture.review && resumed.intent == original)
        await #expect(throws: RestoreRestartFault.lostAcknowledgement) {
            try await fixture.service(unknown).execute(review: resumed.review, intent: original, at: Date())
        }
        let secondRestart = try fixture.registry()
        let receipt = try #require(try await secondRestart.lookup(operationID: fixture.review.operationID))
        #expect(try await secondRestart.pendingRestore(operationID: fixture.review.operationID) == original)
        let recovered = try await fixture.service(secondRestart).recover(
            operationID: fixture.review.operationID, recoveryCode: fixture.backup.recoveryCode)
        let accepted = try await fixture.service(secondRestart).execute(
            review: recovered.review, intent: recovered.intent, at: Date())
        #expect(receipt == .accepted(accepted.receipt))
        #expect(accepted.registry.books.count == 2)
        #expect(try await secondRestart.pendingRestores().isEmpty)
    }

    @Test("Confirmed cancellation persists an opaque tombstone and cannot recreate or execute the original intent")
    func cancellationRetiresOriginalIntentOnly() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let registry = try fixture.registry()
        let original = try await fixture.retain(registry)
        let blocked = try fixture.registry(observer: { stage in
            if stage == .beforeSave { throw RestoreRestartFault.beforeSave }
        })
        await #expect(throws: RestoreRestartFault.beforeSave) {
            try await blocked.abandonRestore(
                operationID: fixture.review.operationID, expected: fixture.review.registry.basis)
        }
        #expect(try await registry.pendingRestores() == [original])
        let unknown = try fixture.registry(observer: { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw RestoreRestartFault.lostAcknowledgement }
        })
        await #expect(throws: RestoreRestartFault.lostAcknowledgement) {
            try await unknown.abandonRestore(
                operationID: fixture.review.operationID, expected: fixture.review.registry.basis)
        }
        let reopened = try fixture.registry()
        #expect(try await reopened.pendingRestores().isEmpty)
        #expect(
            try await reopened.abandonRestore(
                operationID: fixture.review.operationID, expected: fixture.review.registry.basis) == nil)
        await #expect(throws: DomainValidationError.conflict) { try await fixture.retain(reopened) }
        await #expect(throws: DomainValidationError.conflict) {
            try await reopened.executeRetained(fixture.review, intent: original, at: Date())
        }
        #expect(try await reopened.read() == fixture.review.registry)
        await #expect(throws: DomainValidationError.conflict) {
            try await reopened.restore(fixture.review, at: Date())
        }
        #expect(try await reopened.read() == fixture.review.registry)
    }

    @Test("Concurrent restore and cancellation serialize to one accepted copy or one retired intent")
    func concurrentRestoreAndCancellationHaveOneDurableOutcome() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let registry = try fixture.registry()
        let intent = try await fixture.retain(registry)
        let execute = Task { try await registry.executeRetained(fixture.review, intent: intent, at: Date()) }
        let cancel = Task {
            try await fixture.registry().abandonRestore(
                operationID: fixture.review.operationID, expected: fixture.review.registry.basis)
        }
        do { _ = try await execute.value } catch { #expect(error as? DomainValidationError == .conflict) }
        do { _ = try await cancel.value } catch { #expect(error as? DomainValidationError == .conflict) }
        let reopened = try fixture.registry()
        let results = try await reopened.restoreResults()
        let value = try await reopened.read()
        #expect(results.count <= 1)
        #expect(value.books.count == 1 + results.count)
        #expect(try await reopened.pendingRestores().isEmpty)
        await #expect(throws: DomainValidationError.conflict) { try await fixture.retain(reopened) }
    }
}
