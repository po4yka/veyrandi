import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Reviewed isolated local book deletion")
struct NativeLocalRegistryDeletionTests {
    @Test("Retirement removes only the selected restored scope and blocks original restore recreation")
    func deleteRestoredScopePreservesOriginalAndSeparateBackup() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let restored = try await registry.restore(fixture.review, at: Date())
        let descriptor = try #require(restored.registry.books.first { $0.spaceID != fixture.source.basis.spaceID })
        let repository = try SwiftDataLedgerRepository(
            storeURL: descriptor.ledgerURL(in: fixture.disk.directory), spaceID: descriptor.spaceID,
            localOwner: fixture.owner, clock: Date.init)
        let source = try await repository.read(spaceID: descriptor.spaceID)
        let backup = fixture.disk.directory.appending(path: "separate-backup.veyrandi-backup")
        let preferences = fixture.disk.directory.appending(path: "person-preferences-sentinel")
        let bytes = Data("Synthetic separately retained data".utf8)
        try bytes.write(to: backup); try bytes.write(to: preferences)
        #expect(try await registry.importedSources(spaceID: descriptor.spaceID).first?.source == fixture.source)
        let review = try await registry.prepareDeletion(
            source: source.basis, replacementSpaceID: fixture.source.basis.spaceID)
        let accepted = try await registry.delete(review, at: Date())
        #expect(accepted.cleanup == .complete)
        #expect(accepted.registry.books == fixture.before.books)
        #expect(accepted.registry.selectedSpaceID == fixture.source.basis.spaceID)
        #expect(!FileManager.default.fileExists(atPath: descriptor.directoryURL(in: fixture.disk.directory).path))
        #expect(try Data(contentsOf: backup) == bytes)
        #expect(try Data(contentsOf: preferences) == bytes)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.source.basis.spaceID) == fixture.source)
        let reopened = try fixture.registry()
        #expect(try await reopened.deletionReceipt(operationID: review.operationID) == accepted.receipt)
        guard case .deleted(let retired) = try await reopened.lookup(operationID: fixture.review.operationID) else {
            Issue.record("Original restore must remain a deleted outcome"); return
        }
        #expect(retired.operationID == fixture.review.operationID)
        #expect(retired.destinationSpaceIDs == [descriptor.spaceID])
        #expect(try await reopened.delete(review, at: Date()) == accepted)
        await #expect(throws: DomainValidationError.conflict) {
            try await reopened.restore(fixture.review, at: Date())
        }
        #expect(try await reopened.read() == accepted.registry)
        #expect(!FileManager.default.fileExists(atPath: descriptor.directoryURL(in: fixture.disk.directory).path))
    }
}
