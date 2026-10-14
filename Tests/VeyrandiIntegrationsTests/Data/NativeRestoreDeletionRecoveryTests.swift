import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeRestoreDeletionRecoveryTests {
    @Test("Book deletion retires its protected pending restore payload and preserves separate backup files")
    func retiringBookRetiresProtectedReviewInput() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let registry = try fixture.registry()
        _ = try await fixture.retain(registry)
        let separate = fixture.disk.root.appending(path: "separately-saved.backup")
        try fixture.backup.bytes.write(to: separate)
        let deletion = try await registry.prepareDeletion(source: fixture.source.basis, replacementSpaceID: nil)
        let accepted = try await registry.delete(deletion, at: Date())
        #expect(accepted.cleanup == .complete)
        #expect(accepted.registry.books.isEmpty)
        #expect(try await fixture.registry().pendingRestores().isEmpty)
        #expect(try Data(contentsOf: separate) == fixture.backup.bytes)
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.service(fixture.registry()).recover(
                operationID: fixture.review.operationID, recoveryCode: fixture.backup.recoveryCode)
        }
    }

    @Test("A restarted cleanup uses its durable original deletion receipt without the lost review")
    func deferredCleanupRetainsOriginalReceiptForExplicitRetry() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let blocked = try SwiftDataLocalDataRegistry(
            rootURL: fixture.disk.root, currentLedgerURL: fixture.disk.root.appending(path: "ledger.sqlite"),
            currentSpaceID: fixture.source.basis.spaceID, owner: fixture.owner,
            cleanupObserver: { _ in throw RestoreRestartFault.beforeSave })
        let review = try await blocked.prepareDeletion(source: fixture.source.basis, replacementSpaceID: nil)
        let accepted = try await blocked.delete(review, at: Date())
        #expect(accepted.cleanup == .deferred)
        let restarted = try fixture.registry()
        #expect(try await restarted.pendingDeletionCleanup() == [accepted.receipt])
        let wrong = NativeLocalRegistryBasis(
            storeID: UUID(), principal: accepted.registry.basis.principal, revision: accepted.registry.basis.revision)
        await #expect(throws: DomainValidationError.conflict) {
            try await restarted.retryDeletionCleanup(operationID: review.operationID, expected: wrong)
        }
        let completed = try await restarted.retryDeletionCleanup(
            operationID: accepted.receipt.operationID, expected: accepted.registry.basis)
        #expect(completed.receipt == accepted.receipt && completed.cleanup == .complete)
        #expect(completed.registry == accepted.registry)
        #expect(try await restarted.pendingDeletionCleanup().isEmpty)
        #expect(!FileManager.default.fileExists(atPath: fixture.disk.root.appending(path: "ledger.sqlite").path))
        #expect(
            try await restarted.retryDeletionCleanup(
                operationID: review.operationID, expected: accepted.registry.basis) == completed)
    }
}
