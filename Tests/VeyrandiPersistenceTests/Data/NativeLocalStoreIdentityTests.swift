import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

@Suite("Durable local store identity")
struct NativeLocalStoreIdentityTests {
    @Test("A fresh root gets new identifiers that later launches read back from disk")
    func freshRootKeepsItsIdentity() throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        #expect(throws: LedgerPersistenceError.readOnly) {
            try NativeLocalStoreIdentity.loadOrCreate(root: root, createIfMissing: false)
        }
        #expect(!FileManager.default.fileExists(atPath: root.path))
        let created = try NativeLocalStoreIdentity.loadOrCreate(root: root)
        #expect(Set([created.spaceID, created.deviceID, created.ownerID]).count == 3)
        #expect(try NativeLocalStoreIdentity.loadOrCreate(root: root) == created)
        let other = root.appending(path: "other", directoryHint: .isDirectory)
        #expect(try NativeLocalStoreIdentity.loadOrCreate(root: other).spaceID != created.spaceID)
    }

    @Test("A store without its identity file fails closed instead of orphaning the ledger")
    func existingStoreWithoutIdentityFailsClosed() throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try Data().write(to: root.appending(path: "ledger.sqlite-wal"))
        #expect(throws: DomainValidationError.invalidState("local store identity missing")) {
            try NativeLocalStoreIdentity.loadOrCreate(root: root)
        }
        #expect(!FileManager.default.fileExists(atPath: root.appending(path: "local-identity.json").path))
    }

    @Test("A root that holds only restored books fails closed")
    func restoredBooksWithoutIdentityFailClosed() throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(
            at: root.appending(path: "books/\(UUID().uuidString)"), withIntermediateDirectories: true)
        #expect(throws: DomainValidationError.invalidState("local store identity missing")) {
            try NativeLocalStoreIdentity.loadOrCreate(root: root)
        }
    }

    @Test("A damaged identity file is rejected, never replaced")
    func damagedIdentityIsRejected() throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let created = try NativeLocalStoreIdentity.loadOrCreate(root: root)
        let url = root.appending(path: "local-identity.json")
        let text = try #require(String(data: Data(contentsOf: url), encoding: .utf8))
        try Data(text.replacingOccurrences(of: "veyrandi-local-store-identity", with: "other").utf8).write(to: url)
        #expect(throws: LedgerPersistenceError.invalidArchive) { try NativeLocalStoreIdentity.loadOrCreate(root: root) }
        try Data(text.utf8).write(to: url)
        #expect(try NativeLocalStoreIdentity.loadOrCreate(root: root) == created)
    }

    private func temporaryRoot() -> URL {
        FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    }
}
