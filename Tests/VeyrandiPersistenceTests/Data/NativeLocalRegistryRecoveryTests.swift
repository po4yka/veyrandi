import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Native registry restore recovery")
struct NativeLocalRegistryRecoveryTests {
    @Test("Before-save failure and read-only storage remove only unaccepted staging")
    func failedAcceptanceRetainsExistingFilesAndOriginalReview() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let keep = fixture.disk.directory.appending(path: "separate-backup.veyrandi-backup")
        let sentinel = Data("Synthetic unrelated artifact".utf8)
        try sentinel.write(to: keep)
        let failed = try fixture.registry { stage in
            if stage == .beforeSave { throw RegistryRecoveryFault.beforeSave }
        }
        await #expect(throws: RegistryRecoveryFault.beforeSave) {
            try await failed.restore(fixture.review, at: Date())
        }
        #expect(try await fixture.registry().read() == fixture.before)
        #expect(try await fixture.registry().lookup(operationID: fixture.review.operationID) == nil)
        let destination = try #require(fixture.review.destinations.first?.book)
        #expect(!FileManager.default.fileExists(atPath: destination.directoryURL(in: fixture.disk.directory).path))
        #expect(try Data(contentsOf: keep) == sentinel)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.source.basis.spaceID) == fixture.source)
        let denied = try SwiftDataLocalDataRegistry(
            rootURL: fixture.disk.directory, currentLedgerURL: fixture.disk.directory.appending(path: "ledger.sqlite"),
            currentSpaceID: fixture.source.basis.spaceID, owner: fixture.owner, storageAllowsSave: false)
        await #expect(throws: (any Error).self) { try await denied.restore(fixture.review, at: Date()) }
        #expect(try await fixture.registry().read() == fixture.before)
        #expect(!FileManager.default.fileExists(atPath: destination.directoryURL(in: fixture.disk.directory).path))
        let retry = try await fixture.registry().restore(fixture.review, at: Date())
        #expect(retry.receipt.destinations == fixture.review.destinations)
        #expect(retry.registry.books.count == 2)
    }

    @Test("Lost acknowledgement resolves the original durable receipt and exact mapped identities after reopening")
    func lostAcknowledgementNeverCreatesAnotherBook() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let unknown = try fixture.registry { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw RegistryRecoveryFault.lostAcknowledgement }
        }
        await #expect(throws: RegistryRecoveryFault.lostAcknowledgement) {
            try await unknown.restore(fixture.review, at: Date())
        }
        let reopened = try fixture.registry()
        let original = try #require(try await reopened.lookup(operationID: fixture.review.operationID))
        let retry = try await reopened.restore(fixture.review, at: Date())
        #expect(.accepted(retry.receipt) == original)
        #expect(retry.registry.books.count == 2)
        #expect(retry.registry.selectedSpaceID == fixture.review.destinations.first?.book.spaceID)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.source.basis.spaceID) == fixture.source)
        let duplicate = try NativeReviewedLocalRestore.prepare(
            archive: fixture.review.archive, registry: fixture.before, authority: .selectedBook(fixture.source.basis),
            names: ["Different unaccepted destination"], operationID: fixture.review.operationID)
        await #expect(throws: DomainValidationError.conflict) { try await reopened.restore(duplicate, at: Date()) }
        #expect(try await reopened.read() == retry.registry)
    }

    @Test("A changed accepted source invalidates the frozen restore before staging or registry publication")
    func staleGenerationRejectsWithoutSubset() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let account = try Account(
            metadata: .init(spaceID: fixture.source.basis.spaceID, createdAt: Date()),
            name: "Later synthetic account", type: .cash)
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "synthetic later account"), operations: [.account(account)],
            authorDeviceID: UUID())
        let current = try await fixture.disk.repository.commit(command, expectedBasis: fixture.source.basis, at: Date())
        let registry = try fixture.registry()
        await #expect(throws: DomainValidationError.conflict) { try await registry.restore(fixture.review, at: Date()) }
        #expect(try await registry.read() == fixture.before)
        #expect(try await registry.lookup(operationID: fixture.review.operationID) == nil)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.source.basis.spaceID) == current.read)
        let destination = try #require(fixture.review.destinations.first?.book)
        #expect(!FileManager.default.fileExists(atPath: destination.directoryURL(in: fixture.disk.directory).path))
    }
}

private enum RegistryRecoveryFault: Error { case beforeSave, lostAcknowledgement }

struct RegistryRecoveryFixture {
    let disk: NativeAnalysisDiskFixture
    let source: FinancialEngineRead
    let owner: LocalIdentity
    let before: NativeLocalRegistryRead
    let review: NativeReviewedLocalRestore

    static func make() async throws -> Self {
        let disk = try await NativeAnalysisDiskFixture.make()
        let source = try await disk.repository.read(spaceID: disk.request.run.metadata.spaceID)
        let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic analysis owner")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: disk.directory, currentLedgerURL: disk.directory.appending(path: "ledger.sqlite"),
            currentSpaceID: source.basis.spaceID, owner: owner)
        let before = try await registry.read()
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
        return try .init(
            disk: disk, source: source, owner: owner, before: before,
            review: .prepare(
                archive: archive, registry: before, authority: .selectedBook(source.basis),
                names: ["Recovered local book"]))
    }

    func registry(
        _ observer: (@Sendable (LedgerCommitStage) throws -> Void)? = nil
    ) throws -> SwiftDataLocalDataRegistry {
        try .init(
            rootURL: disk.directory, currentLedgerURL: disk.directory.appending(path: "ledger.sqlite"),
            currentSpaceID: source.basis.spaceID, owner: owner, commitObserver: observer)
    }
}
