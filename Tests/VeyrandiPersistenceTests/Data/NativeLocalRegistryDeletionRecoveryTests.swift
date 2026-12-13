import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Scoped local deletion recovery")
struct NativeLocalRegistryDeletionRecoveryTests {
    @Test("Last-book retirement persists an empty registry and rejects a previously mounted repository")
    func lastBookNeverRecreatesItsRetiredNamespace() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let keep = fixture.disk.directory.appending(path: "currency.sqlite")
        let bytes = Data("Synthetic person preference sentinel".utf8)
        try bytes.write(to: keep)
        let owned = NativeLocalBookStore.allCases.filter { $0 != .ledger }.flatMap {
            NativeLocalBookStore.files(of: fixture.disk.directory.appending(path: $0.rawValue))
        }
        for url in owned where !FileManager.default.fileExists(atPath: url.path) { try Data().write(to: url) }
        let review = try await registry.prepareDeletion(source: fixture.source.basis, replacementSpaceID: nil)
        let accepted = try await registry.delete(review, at: Date())
        #expect(owned.allSatisfy { !FileManager.default.fileExists(atPath: $0.path) })
        #expect(accepted.registry.books.isEmpty)
        #expect(accepted.registry.selectedSpaceID == nil)
        #expect(accepted.cleanup == .complete)
        #expect(try await fixture.registry().read() == accepted.registry)
        #expect(try Data(contentsOf: keep) == bytes)
        #expect(!FileManager.default.fileExists(atPath: fixture.disk.directory.appending(path: "ledger.sqlite").path))
        await #expect(throws: (any Error).self) {
            try await fixture.disk.repository.read(spaceID: fixture.source.basis.spaceID)
        }
        #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try SwiftDataLedgerRepository(
                storeURL: fixture.disk.directory.appending(path: "ledger.sqlite"),
                spaceID: fixture.source.basis.spaceID, localOwner: fixture.owner, clock: Date.init)
        }
        #expect(!FileManager.default.fileExists(atPath: fixture.disk.directory.appending(path: "ledger.sqlite").path))
    }

    @Test("Before-save failure preserves the book, and unknown acceptance resolves only its original retirement")
    func deletionFailureAndLostAcknowledgementKeepOriginalScope() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let review = try await fixture.registry().prepareDeletion(source: fixture.source.basis, replacementSpaceID: nil)
        let failed = try fixture.registry { stage in
            if stage == .beforeSave { throw DeletionRecoveryFault.beforeSave }
        }
        await #expect(throws: DeletionRecoveryFault.beforeSave) { try await failed.delete(review, at: Date()) }
        #expect(try await fixture.registry().read() == fixture.before)
        #expect(try await fixture.registry().deletionReceipt(operationID: review.operationID) == nil)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.source.basis.spaceID) == fixture.source)
        let unknown = try fixture.registry { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw DeletionRecoveryFault.lostAcknowledgement }
        }
        await #expect(throws: DeletionRecoveryFault.lostAcknowledgement) {
            try await unknown.delete(review, at: Date())
        }
        let reopened = try fixture.registry()
        let original = try #require(try await reopened.deletionReceipt(operationID: review.operationID))
        #expect(try await reopened.read().books.isEmpty)
        let retry = try await reopened.delete(review, at: Date())
        #expect(retry.receipt == original)
        #expect(retry.cleanup == .complete)
        #expect(try await reopened.delete(review, at: Date()) == retry)
    }

    @Test("Cleanup failure reports deferred local removal and original retry completes only owned files")
    func deferredCleanupRetainsReceiptAndPersonPreferences() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let root = fixture.disk.directory
        let owned = root.appending(path: "basis-entry-drafts.sqlite")
        let keep = root.appending(path: "separate-backup.veyrandi-backup")
        let bytes = Data("Synthetic retained file".utf8)
        try bytes.write(to: owned); try bytes.write(to: keep)
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: root, currentLedgerURL: root.appending(path: "ledger.sqlite"),
            currentSpaceID: fixture.source.basis.spaceID, owner: fixture.owner,
            cleanupObserver: { _ in throw DeletionRecoveryFault.cleanup })
        let review = try await registry.prepareDeletion(source: fixture.source.basis, replacementSpaceID: nil)
        let deferred = try await registry.delete(review, at: Date())
        #expect(deferred.cleanup == .deferred)
        #expect(deferred.registry.books.isEmpty)
        #expect(try Data(contentsOf: owned) == bytes)
        #expect(try Data(contentsOf: keep) == bytes)
        let retry = try await fixture.registry().delete(review, at: Date())
        #expect(retry.receipt == deferred.receipt)
        #expect(retry.cleanup == .complete)
        #expect(!FileManager.default.fileExists(atPath: owned.path))
        #expect(try Data(contentsOf: keep) == bytes)
    }
}

private enum DeletionRecoveryFault: Error { case beforeSave, lostAcknowledgement, cleanup }
