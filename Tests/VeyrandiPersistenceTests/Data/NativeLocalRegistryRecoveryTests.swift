import Foundation
import SwiftData
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiPersistence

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
struct NativePairedTransferTests {
    @Test func durableDecisionSurvivesInterruptedWritesAndBindsBothAuthorities() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        _ = try await registry.restore(fixture.review, at: Date())
        let books = try await registry.transferBooks(at: Date())
        #expect(books.count == 2)
        let first = books[0], second = books[1]
        let from = try #require(first.read.ledger.units.first)
        let targetUnit = try #require(second.read.ledger.units.first(where: { $0.currency == from.currency }))
        let date = try #require(first.read.ledger.openings.last?.date)
        let money = try Money("12.34", currency: from.currency)
        let transfer = try NativeBookTransfer(
            source: .init(read: first.read, unit: from, authority: first.authority),
            destination: .init(read: second.read, unit: targetUnit, authority: second.authority),
            amount: money, received: money, date: date, device: UUID(), at: Date())
        let oneBook = try SwiftDataLedgerRepository(
            storeURL: first.book.ledgerURL(in: fixture.disk.directory),
            spaceID: first.book.spaceID, localOwner: fixture.owner, clock: Date.init)
        await #expect(throws: DomainValidationError.invalidState("bilateral transfer requires both books")) {
            try await oneBook.commit(transfer.outgoing.command, expectedBasis: first.read.basis, at: Date())
        }
        let failed = try fixture.registry { if $0 == .beforeSave { throw RegistryRecoveryFault.beforeSave } }
        await #expect(throws: RegistryRecoveryFault.beforeSave) {
            try await failed.commitTransfer(transfer, at: Date())
        }
        let unaccepted = try await fixture.registry().transferBooks(at: Date())
        #expect(unaccepted.map { $0.read.basis } == books.map { $0.read.basis })
        try await verifyAbandonedStage(oneBook, original: first.read)
        let access = NativeSpaceAccessDisk(root: fixture.disk.directory)
        try access.save(.init(spaceID: second.book.spaceID, role: .viewer, issuedAt: Date()))
        await #expect(throws: NativeSpaceAccessError.notAllowed) {
            try await registry.commitTransfer(transfer, at: Date())
        }
        try access.save(.init(spaceID: second.book.spaceID, role: .editor, issuedAt: Date()))
        await #expect(throws: DomainValidationError.conflict) {
            try await registry.commitTransfer(transfer, at: Date())
        }
        try access.remove(spaceID: second.book.spaceID)
        let lost = try fixture.registry {
            if $0 == .afterSaveBeforeAcknowledgement { throw RegistryRecoveryFault.lostAcknowledgement }
        }
        await #expect(throws: RegistryRecoveryFault.lostAcknowledgement) {
            try await lost.commitTransfer(transfer, at: Date())
        }
        try await fixture.registry().commitTransfer(transfer, at: Date())
        let reopened = try await fixture.registry().transferBooks(at: Date())
        #expect(reopened.map { $0.read.ledger.events.count } == books.map { $0.read.ledger.events.count + 1 })
        let posted = try reopened.map { try #require($0.read.ledger.events.last) }
        try transfer.correlation.requireSideEvents(source: posted[0], destination: posted[1])
        try await verifyLocalSides(reopened, transfer: transfer, fixture: fixture)
        try await verifyDeletion(reopened, transfer: transfer, fixture: fixture)
    }

    private func verifyAbandonedStage(
        _ repository: SwiftDataLedgerRepository, original: FinancialEngineRead
    ) async throws {
        let head = FetchDescriptor<StoredLedgerHead>()
        #expect(try repository.makeContext().fetch(head).first?.preparedTransfer != nil)
        #expect(try await repository.read(spaceID: original.basis.spaceID) == original)
        #expect(try repository.makeContext().fetch(head).first?.preparedTransfer == nil)
    }

    private func verifyDeletion(
        _ books: [NativeTransferBook], transfer: NativeBookTransfer, fixture: RegistryRecoveryFixture
    ) async throws {
        let registry = try fixture.registry()
        let selected = try await registry.read().selectedSpaceID
        let removed = try #require(books.first { $0.book.spaceID == selected })
        let other = try #require(books.first { $0.book.spaceID != selected })
        let review = try await registry.prepareDeletion(
            source: removed.read.basis, replacementSpaceID: other.book.spaceID)
        let stray = fixture.disk.directory.appending(path: "book-transfers").appending(path: ".DS_Store")
        let unrelated = Data("Synthetic unrelated file".utf8)
        try unrelated.write(to: stray)
        #expect(try await registry.delete(review, at: Date()).cleanup == .complete)
        #expect(try Data(contentsOf: stray) == unrelated)
        let url = fixture.disk.directory.appending(path: "book-transfers").appending(
            path: transfer.correlation.id.rawValue.uuidString)
        let receipt = try String(contentsOf: url, encoding: .utf8)
        #expect(!receipt.contains(removed.book.spaceID.rawValue.uuidString))
        #expect(receipt.contains(other.book.spaceID.rawValue.uuidString))
        #expect(try await registry.transferBooks(at: Date()).first?.read == other.read)
        let last = try await registry.prepareDeletion(source: other.read.basis, replacementSpaceID: nil)
        #expect(try await registry.delete(last, at: Date()).cleanup == .complete)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    private func verifyLocalSides(
        _ reopened: [NativeTransferBook], transfer: NativeBookTransfer, fixture: RegistryRecoveryFixture
    ) async throws {
        for item in reopened {
            let repo = try SwiftDataLedgerRepository(
                storeURL: item.book.ledgerURL(in: fixture.disk.directory),
                spaceID: item.book.spaceID, localOwner: fixture.owner, clock: Date.init)
            let materialized = try await repo.read(spaceID: item.book.spaceID)
            #expect(materialized == item.read)
            #expect(try await repo.read(spaceID: item.book.spaceID) == materialized)
            let exported = try await repo.syncCommands(spaceID: item.book.spaceID).map(\.command.operationID)
            let (here, other) =
                item.book.spaceID == transfer.outgoing.basis.spaceID
                ? (transfer.outgoing, transfer.incoming) : (transfer.incoming, transfer.outgoing)
            #expect(exported.contains(here.command.identity.operationID))
            #expect(!exported.contains(other.command.identity.operationID))
        }
    }
}
