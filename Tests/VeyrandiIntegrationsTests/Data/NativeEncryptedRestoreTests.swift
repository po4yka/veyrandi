import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeEncryptedRestoreTests {
    @Test("An actual encrypted local file restores reviewed financial facts into a private fresh namespace")
    func authenticatedFileCreatesOnlyReviewedPrivateCopies() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let protected = try CryptoKitNativeBackupProtection().seal(NativeDataArchiveEncoder().encode(fixture.archive))
        let url = fixture.root.appending(path: "separate-synthetic.backup")
        try protected.bytes.write(to: url)
        let preparation = NativeDataRestorePreparation(
            files: NativeLocalBackupFileReader(), encoder: NativeDataArchiveEncoder(),
            protection: CryptoKitNativeBackupProtection())
        let recovered = try preparation.open(atURL: url, recoveryCode: protected.recoveryCode)
        #expect(recovered.archive == fixture.archive)
        #expect(recovered.artifactID == protected.artifactID)
        #expect(recovered.ciphertext == protected.bytes)
        let source = try #require(fixture.archive.books.first?.source)
        let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic restore owner")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: fixture.root, currentLedgerURL: fixture.root.appending(path: "ledger.sqlite"),
            currentSpaceID: source.basis.spaceID, owner: owner)
        let before = try await registry.read()
        let review = try NativeReviewedLocalRestore.prepare(
            archive: recovered.archive, registry: before, authority: .selectedBook(source.basis),
            names: ["Private recovered"])
        let accepted = try await registry.restore(review, at: Date())
        let destination = try #require(accepted.receipt.destinations.first?.book)
        #expect(destination.spaceID != source.basis.spaceID && destination.storeID != source.basis.storeID)
        let repository = try SwiftDataLedgerRepository(
            storeURL: destination.ledgerURL(in: fixture.root), spaceID: destination.spaceID, localOwner: owner,
            clock: Date.init)
        let read = try await repository.read(spaceID: destination.spaceID)
        #expect(read.ledger.accounts.map(\.name) == source.ledger.accounts.map(\.name))
        #expect(read.ledger.openings.map(\.amount) == source.ledger.openings.map(\.amount))
        #expect(read.ledger.journal.isEmpty)
        #expect(try await registry.importedSources(spaceID: destination.spaceID).first?.source == source)
        #expect(try Data(contentsOf: url) == protected.bytes)
    }

    @Test("An empty checked registry restores fresh private identities without reviving deleted data")
    func emptyRegistryHasItsOwnRestoreAuthority() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let source = try #require(fixture.archive.books.first?.source)
        let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic restore owner")
        let url = fixture.root.appending(path: "ledger.sqlite")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: fixture.root, currentLedgerURL: url, currentSpaceID: source.basis.spaceID, owner: owner)
        let deletion = try await registry.prepareDeletion(source: source.basis, replacementSpaceID: nil)
        let deleted = try await registry.delete(deletion, at: Date())
        let review = try NativeReviewedLocalRestore.prepare(
            archive: fixture.archive, registry: deleted.registry, authority: .emptyRegistry(deleted.registry.basis),
            names: ["Private recovery after deletion"])
        let accepted = try await registry.restore(review, at: Date())
        #expect(accepted.registry.books.count == 1)
        #expect(accepted.registry.selectedSpaceID == review.destinations.first?.book.spaceID)
        #expect(try await registry.restore(review, at: Date()) == accepted)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }
}
