import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeLocalRegistryCreationTests {
    @Test("A new reviewed local book after last deletion uses fresh identities and survives original retry")
    func freshBookDoesNotReviveRetiredNamespace() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let deletion = try await registry.prepareDeletion(source: fixture.source.basis, replacementSpaceID: nil)
        let deleted = try await registry.delete(deletion, at: Date())
        let review = try await registry.prepareCreation(name: "New synthetic book")
        #expect(review.registry == deleted.registry)
        #expect(review.book.spaceID != fixture.source.basis.spaceID)
        #expect(review.book.storeID != fixture.source.basis.storeID)
        let accepted = try await registry.create(review, at: Date())
        #expect(accepted.registry.books == [review.book])
        #expect(accepted.registry.selectedSpaceID == review.book.spaceID)
        let fresh = try SwiftDataLedgerRepository(
            storeURL: review.book.ledgerURL(in: fixture.disk.directory), spaceID: review.book.spaceID,
            localOwner: fixture.owner, clock: Date.init)
        let read = try await fresh.read(spaceID: review.book.spaceID)
        #expect(read.ledger.accounts.isEmpty)
        #expect(read.ledger.journal.isEmpty)
        #expect(read.ledger.execution.importedReceipts.isEmpty)
        #expect(read.basis.storeID == review.book.storeID)
        #expect(try await registry.importedSources(spaceID: review.book.spaceID).isEmpty)
        #expect(try await fixture.registry().read() == accepted.registry)
        #expect(try await fixture.registry().create(review, at: Date()) == accepted)
        #expect(
            try await fixture.registry().creationReceipt(operationID: review.operationID) == .accepted(accepted.receipt)
        )
        #expect(!FileManager.default.fileExists(atPath: fixture.disk.directory.appending(path: "ledger.sqlite").path))
    }
}
