import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeRestoreDestinationRetirementTests {
    enum ReusedIdentity: CaseIterable { case space, store, directory }
    @Test("A new restore cannot reuse any identity of a retired private namespace", arguments: ReusedIdentity.allCases)
    func retiredNamespaceCannotBeRecreated(reused: ReusedIdentity) async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let accepted = try await registry.restore(fixture.review, at: Date())
        let original = try #require(accepted.receipt.destinations.first?.book)
        let repository = try SwiftDataLedgerRepository(
            storeURL: original.ledgerURL(in: fixture.disk.directory), spaceID: original.spaceID,
            localOwner: fixture.owner, clock: Date.init)
        let source = try await repository.read(spaceID: original.spaceID)
        let deletion = try await registry.prepareDeletion(
            source: source.basis, replacementSpaceID: fixture.source.basis.spaceID)
        let deleted = try await registry.delete(deletion, at: Date())
        let retiredDirectory: UUID
        if case .restored(let identity) = original.location {
            retiredDirectory = identity
        } else {
            Issue.record("Expected a private restored directory"); return
        }
        let destination = try NativeLocalBook(
            spaceID: reused == .space ? original.spaceID : SpaceID(),
            storeID: reused == .store ? original.storeID : UUID(), name: "Synthetic forbidden reuse",
            location: .restored(directoryID: reused == .directory ? retiredDirectory : UUID()))
        let review = try NativeReviewedLocalRestore(
            operationID: UUID(), archive: fixture.review.archive, registry: deleted.registry,
            authority: .selectedBook(fixture.source.basis),
            destinations: [.init(sourceSpaceID: fixture.source.basis.spaceID, book: destination)])
        await #expect(throws: DomainValidationError.conflict) { try await registry.restore(review, at: Date()) }
        #expect(try await registry.read() == deleted.registry)
        #expect(try await registry.lookup(operationID: review.operationID) == nil)
        #expect(!FileManager.default.fileExists(atPath: destination.directoryURL(in: fixture.disk.directory).path))
    }
}
