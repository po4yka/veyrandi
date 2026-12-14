import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeLocalRegistryBootstrapTests {
    @Test("Registry-first startup creates the actual trusted empty ledger once")
    func freshRegistryCanRegisterANonexistentLedger() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appending(path: "ledger.sqlite")
        let space = SpaceID()
        let owner = try LocalIdentity(displayName: "Synthetic fresh owner")
        #expect(!FileManager.default.fileExists(atPath: url.path))
        #expect(throws: LedgerPersistenceError.readOnly) {
            try SwiftDataLocalDataRegistry(
                rootURL: root, currentLedgerURL: url, currentSpaceID: space, owner: owner, storageAllowsSave: false)
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.path).isEmpty)
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: root, currentLedgerURL: url, currentSpaceID: space, owner: owner)
        let registered = try await registry.read()
        let reader = try SwiftDataLocalDataRegistry(
            rootURL: root, currentLedgerURL: url, currentSpaceID: space, owner: owner, storageAllowsSave: false)
        #expect(try await reader.read() == registered)
        let descriptor = try #require(registered.books.first)
        #expect(registered.books.count == 1)
        #expect(registered.selectedSpaceID == space)
        #expect(descriptor.spaceID == space)
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: space, localOwner: owner, clock: Date.init)
        let source = try await repository.read(spaceID: space)
        let empty = try LedgerBook(spaceID: space)
        #expect(source.ledger == empty)
        #expect(source.basis.storeID == descriptor.storeID)
        #expect(source.basis.principal == owner.id)
        #expect(try await registry.read() == registered)
        let deletion = try await registry.prepareDeletion(source: source.basis, replacementSpaceID: nil)
        let deleted = try await registry.delete(deletion, at: Date())
        #expect(deleted.cleanup == .complete)
        let reopened = try SwiftDataLocalDataRegistry(
            rootURL: root, currentLedgerURL: url, currentSpaceID: space, owner: owner)
        #expect(try await reopened.read() == deleted.registry)
        #expect(deleted.registry.books.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }
    @Test("A present ledger with another trusted namespace is never replaced by bootstrap")
    func existingTrustedNamespaceIsPreserved() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appending(path: "ledger.sqlite")
        let originalSpace = SpaceID()
        let owner = try LocalIdentity(displayName: "Synthetic existing owner")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: originalSpace, localOwner: owner, clock: Date.init)
        let original = try await repository.read(spaceID: originalSpace)
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: root, currentLedgerURL: url, currentSpaceID: SpaceID(), owner: owner)
        await #expect(throws: LedgerPersistenceError.invalidArchive) { try await registry.read() }
        #expect(try await repository.read(spaceID: originalSpace) == original)
        await #expect(throws: LedgerPersistenceError.invalidArchive) { try await registry.read() }
    }

}
