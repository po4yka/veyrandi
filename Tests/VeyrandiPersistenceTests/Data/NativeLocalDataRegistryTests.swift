import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Actual native local registry")
struct NativeLocalDataRegistryTests {
    @Test("A reviewed archive becomes a real separately owned book with an original durable restore receipt")
    func restoreReopensSeparateBookAndOriginalReceipt() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let source = try await fixture.repository.read(spaceID: fixture.request.run.metadata.spaceID)
        let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic analysis owner")
        let preferences = try NativeDataPersonalPreferences(
            entry: .init(), currency: .init(reportingCurrency: .eur), notifications: .fresh(),
            presentation: .init(appearance: .init(), interface: .init(), deviceAuthenticationEnabled: false))
        let snapshot = try NativeDataBookSnapshot(
            source: source,
            connectors: .init(basis: source.basis, connections: [], receipts: []),
            inputs: .init(
                drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                local: .init(cancelledCommands: [], overview: .fresh(for: source))))
        let archive = try NativeDataArchive(
            capturedAt: Date(), books: [snapshot], preferences: preferences,
            evidence: .init(protectedRestores: [], deliveryHistory: []))
        let currentURL = fixture.directory.appending(path: "ledger.sqlite")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: fixture.directory, currentLedgerURL: currentURL, currentSpaceID: source.basis.spaceID, owner: owner
        )
        let before = try await registry.read()
        let review = try NativeReviewedLocalRestore.prepare(
            archive: archive, registry: before, authority: .selectedBook(source.basis),
            names: ["Restored synthetic book"])
        let accepted = try await registry.restore(review, at: Date())
        let reopenedRegistry = try SwiftDataLocalDataRegistry(
            rootURL: fixture.directory, currentLedgerURL: currentURL, currentSpaceID: source.basis.spaceID, owner: owner
        )
        #expect(try await reopenedRegistry.lookup(operationID: review.operationID) == .accepted(accepted.receipt))
        #expect(try await reopenedRegistry.read() == accepted.registry)
        #expect(accepted.registry.books.count == 2)
        let restoredDescriptor = try #require(review.destinations.first?.book)
        #expect(restoredDescriptor.spaceID != source.basis.spaceID)
        let restoredRepository = try SwiftDataLedgerRepository(
            storeURL: restoredDescriptor.ledgerURL(in: fixture.directory),
            spaceID: restoredDescriptor.spaceID, localOwner: owner, clock: Date.init)
        let restoredRead = try await restoredRepository.read(spaceID: restoredDescriptor.spaceID)
        #expect(restoredRead.basis.storeID == restoredDescriptor.storeID)
        #expect(accepted.receipt.destinations == review.destinations)
        let restoredUnit = try #require(restoredRead.ledger.units.first)
        #expect(
            try restoredRead.ledger.balance(
                for: .init(spaceID: restoredDescriptor.spaceID, id: restoredUnit.id), asOf: fixture.request.cutoff
            )
            .basis == .anchored(Money("100.25", currency: .eur)))
        #expect(restoredRead.ledger.journal.isEmpty)
        #expect(restoredRead.ledger.execution.importedReceipts.count == source.ledger.journal.count)
        #expect(try await reopenedRegistry.importedSources(spaceID: restoredDescriptor.spaceID).first?.source == source)
        #expect(try await fixture.repository.read(spaceID: source.basis.spaceID) == source)
        let replay = try await reopenedRegistry.restore(review, at: Date())
        #expect(replay == accepted)
        #expect(try await restoredRepository.read(spaceID: restoredDescriptor.spaceID) == restoredRead)
        #expect(try await reopenedRegistry.read().books.count == 2)
    }
}
