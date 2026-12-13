import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiPersistence

struct NativeBookStoreRetirementTests {
    @Test("Accepted retirement blocks the attachment, life and purchase stores of the deleted book")
    func lateStoresCannotReadWriteOrReopenRetiredBookFiles() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let folder = fixture.disk.directory, space = fixture.space
        let attachmentsURL = folder.appending(path: NativeLocalBookStore.attachments.rawValue)
        let lifeURL = folder.appending(path: NativeLocalBookStore.life.rawValue)
        let purchasesURL = folder.appending(path: NativeLocalBookStore.purchases.rawValue)
        let attachments = try SwiftDataAttachmentStore(storeURL: attachmentsURL, spaceID: space)
        let life = try SwiftDataLifeBookStore(storeURL: lifeURL, spaceID: space)
        let purchases = try SwiftDataPurchaseDecisionStore(storeURL: purchasesURL, spaceID: space)
        let owner = NativeAttachmentOwner.event(EntityID<LedgerEvent>())
        let body = Data("synthetic receipt image".utf8)
        let added = try await attachments.add(body, contentType: "image/jpeg", to: owner, at: Date())
        let identity = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic capture owner")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: folder, currentLedgerURL: folder.appending(path: "ledger.sqlite"),
            currentSpaceID: space, owner: identity, cleanupObserver: { _ in throw BookStoreRetirementFault.cleanup })
        let review = try await registry.prepareDeletion(source: source.basis, replacementSpaceID: nil)
        #expect(try await registry.delete(review, at: Date()).cleanup == .deferred)

        let retired = DomainValidationError.invalidState("retired local book")
        await #expect(throws: retired) { try await attachments.content(of: added.id) }
        await #expect(throws: retired) { try await attachments.attachments(for: owner) }
        await #expect(throws: retired) {
            try await attachments.add(body, contentType: "image/jpeg", to: owner, at: Date())
        }
        await #expect(throws: retired) { try await attachments.remove(added.id) }
        await #expect(throws: retired) {
            try await attachments.archivedAttachments(of: [owner], includingContent: true)
        }
        await #expect(throws: retired) { try await life.read() }
        await #expect(throws: retired) { try await life.save(.empty, expectedRevision: 0) }
        await #expect(throws: retired) { try await purchases.read() }
        await #expect(throws: retired) { try await purchases.save(NativePurchaseBook(), expectedRevision: .initial) }
        #expect(throws: retired) { try SwiftDataAttachmentStore(storeURL: attachmentsURL, spaceID: space) }
        #expect(throws: retired) { try SwiftDataLifeBookStore(storeURL: lifeURL, spaceID: space) }
        #expect(throws: retired) { try SwiftDataPurchaseDecisionStore(storeURL: purchasesURL, spaceID: space) }
    }
}

extension NativeBookStoreRetirementTests {
    @Test func creatingAStoreDirectoryKeepsItsOriginalGate() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let first = LedgerStoreGate.forStore(directory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }
        let opened = URL(filePath: directory.path, directoryHint: .isDirectory)
        #expect(LedgerStoreGate.forStore(opened) === first)
    }

    @Test func aFailedDeletionKeepsTheBookWritable() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let folder = fixture.disk.directory
        let identity = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic capture owner")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: folder, currentLedgerURL: folder.appending(path: "ledger.sqlite"), currentSpaceID: fixture.space,
            owner: identity, commitObserver: { if $0 == .beforeSave { throw BookStoreRetirementFault.cleanup } })
        let review = try await registry.prepareDeletion(source: source.basis, replacementSpaceID: nil)
        await #expect(throws: BookStoreRetirementFault.cleanup) { try await registry.delete(review, at: Date()) }
        let life = try SwiftDataLifeBookStore(
            storeURL: folder.appending(path: NativeLocalBookStore.life.rawValue), spaceID: fixture.space)
        let original = try await life.read()
        #expect(try await life.save(original, expectedRevision: original.revision).revision == original.revision + 1)
    }

    @Test("After a restart with deferred cleanup, the stores of the deleted book stay refused")
    func deferredCleanupKeepsTheBookRetiredAfterARestart() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let folder = fixture.disk.directory, space = fixture.space
        let identity = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic capture owner")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: folder, currentLedgerURL: folder.appending(path: "ledger.sqlite"),
            currentSpaceID: space, owner: identity, cleanupObserver: { _ in throw BookStoreRetirementFault.cleanup })
        let review = try await registry.prepareDeletion(source: source.basis, replacementSpaceID: nil)
        #expect(try await registry.delete(review, at: Date()).cleanup == .deferred)

        let restarted = folder.deletingLastPathComponent().appending(path: "restart-\(UUID().uuidString)")
        try FileManager.default.copyItem(at: folder, to: restarted)
        defer { try? FileManager.default.removeItem(at: restarted) }
        let ledgerURL = restarted.appending(path: "ledger.sqlite")
        let reopened = try SwiftDataLocalDataRegistry(
            rootURL: restarted, currentLedgerURL: ledgerURL, currentSpaceID: space, owner: identity,
            cleanupObserver: { _ in throw BookStoreRetirementFault.cleanup })
        #expect(try await reopened.pendingDeletionCleanup().count == 1)

        let retired = DomainValidationError.invalidState("retired local book")
        #expect(throws: retired) {
            try SwiftDataLedgerRepository(storeURL: ledgerURL, spaceID: space, localOwner: identity, clock: Date.init)
        }
        #expect(throws: retired) {
            try SwiftDataAttachmentStore(
                storeURL: restarted.appending(path: NativeLocalBookStore.attachments.rawValue), spaceID: space)
        }
    }
}

private enum BookStoreRetirementFault: Error { case cleanup }
