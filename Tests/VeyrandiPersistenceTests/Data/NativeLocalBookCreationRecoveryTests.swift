import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiPersistence

@Suite("Native local book creation recovery")
struct NativeLocalBookCreationRecoveryTests {
    @Test("A creation lookup before the registry exists finds nothing and installs no book")
    func lookupWithoutRegistryFindsNothing() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let ledger = directory.appending(path: "ledger.sqlite")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: directory, currentLedgerURL: ledger, currentSpaceID: SpaceID(),
            owner: LocalIdentity(displayName: "Synthetic creation owner"))
        #expect(try await registry.creationReceipt(operationID: UUID()) == nil)
        #expect(!FileManager.default.fileExists(atPath: ledger.path))
    }

    #if os(iOS)
        @Test func sqliteProtectionKeepsStrongerClassesAndRepairsUnprotectedFiles() throws {
            #expect(!NativeBookDirectory.hasFileProtection(nil))
            #expect(!NativeBookDirectory.hasFileProtection(URLFileProtection.none))
            for level in [URLFileProtection.complete, .completeUnlessOpen, .completeUntilFirstUserAuthentication] {
                #expect(NativeBookDirectory.hasFileProtection(level))
            }
            let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            try NativeBookDirectory.create(directory, withParents: true)
            defer { try? FileManager.default.removeItem(at: directory) }
            let database = directory.appending(path: "ledger.sqlite")
            let probe = directory.appending(path: "probe")
            try Data([1]).write(to: probe)
            try (probe as NSURL).setResourceValue(URLFileProtection.complete.rawValue, forKey: .fileProtectionKey)
            let keepsClasses = try probe.resourceValues(forKeys: [.fileProtectionKey]).fileProtection == .complete
            let inputs: [(String, URLFileProtection)] = [
                ("", .complete), ("-wal", .none), ("-shm", .completeUnlessOpen),
            ]
            let files = try inputs.map { suffix, requested in
                var file = URL(filePath: database.path + suffix)
                try Data([1]).write(to: file)
                try (file as NSURL).setResourceValue(requested.rawValue, forKey: .fileProtectionKey)
                file.removeCachedResourceValue(forKey: .fileProtectionKey)
                let original = try #require(file.resourceValues(forKeys: [.fileProtectionKey]).fileProtection)
                #if targetEnvironment(simulator)
                    if requested != .none {
                        #expect(original == (keepsClasses ? requested : .completeUntilFirstUserAuthentication))
                    }
                #else
                    #expect(original == requested)
                #endif
                return (file.path, original)
            }
            try NativeBookDirectory.protectSQLite(at: database)
            for (path, original) in files {
                let file = URL(filePath: path)
                let level = try #require(file.resourceValues(forKeys: [.fileProtectionKey]).fileProtection)
                #expect(level == (original == .none ? .completeUntilFirstUserAuthentication : original))
                #expect(try Data(contentsOf: file) == Data([1]))
            }
        }
    #endif

    #if os(macOS)
        @Test func aMacVolumeWithFileProtectionRepairsAnUnprotectedStoreFile() throws {
            let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            try NativeBookDirectory.create(directory, withParents: true)
            defer { try? FileManager.default.removeItem(at: directory) }
            guard try NativeBookDirectory.supportsFileProtection(at: directory) else { return }
            var database = directory.appending(path: "ledger.sqlite")
            try Data([1]).write(to: database)
            try (database as NSURL).setResourceValue(URLFileProtection.none.rawValue, forKey: .fileProtectionKey)
            try NativeBookDirectory.protectSQLite(at: database)
            database.removeCachedResourceValue(forKey: .fileProtectionKey)
            let level = try database.resourceValues(forKeys: [.fileProtectionKey]).fileProtection
            #expect(level == .completeUntilFirstUserAuthentication)
            #expect(try Data(contentsOf: database) == Data([1]))
        }
    #endif

    @Test("A deleted created book answers its receipt as retired and refuses the original retry")
    func deletedCreationIsRetired() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        _ = try await emptied(registry, fixture: fixture)
        let review = try await registry.prepareCreation(name: "Synthetic short-lived book")
        let accepted = try await registry.create(review, at: Date())
        let created = try await basis(of: review.book, fixture: fixture)
        #if os(iOS)
            let url = review.book.ledgerURL(in: fixture.disk.directory)
            #expect(FileManager.default.fileExists(atPath: url.path))
            for path in [url.path, url.path + "-wal", url.path + "-shm"]
            where FileManager.default.fileExists(atPath: path) {
                let file = URL(filePath: path)
                let protection = try #require(file.resourceValues(forKeys: [.fileProtectionKey]).fileProtection)
                #expect(protection != URLFileProtection.none)
            }
        #endif
        let removal = try await registry.prepareDeletion(source: created, replacementSpaceID: nil)
        let removed = try await registry.delete(removal, at: Date())
        #expect(removed.registry.books.isEmpty)
        let lookup = try await fixture.registry().creationReceipt(operationID: review.operationID)
        guard case .deleted(let tombstone) = lookup else {
            Issue.record("Expected a retired creation, found \(String(describing: lookup))")
            return
        }
        #expect(tombstone.operationID == review.operationID)
        #expect(tombstone.spaceID == review.book.spaceID)
        #expect(tombstone.storeID == review.book.storeID)
        #expect(tombstone.canonicalDigest == accepted.receipt.canonicalDigest)
        await #expect(throws: DomainValidationError.conflict) { try await registry.create(review, at: Date()) }
        #expect(try await fixture.registry().read() == removed.registry)
        #expect(!FileManager.default.fileExists(atPath: review.book.directoryURL(in: fixture.disk.directory).path))
    }

    @Test("A changed review under an accepted operation is refused and the original retry replays")
    func changedReviewUnderAcceptedOperationIsRefused() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        _ = try await emptied(registry, fixture: fixture)
        let review = try await registry.prepareCreation(name: "Synthetic household book")
        let accepted = try await registry.create(review, at: Date())
        let changed = try NativeReviewedLocalBookCreation(
            operationID: review.operationID, registry: review.registry,
            book: NativeLocalBook(
                spaceID: SpaceID(), storeID: UUID(), name: "Different synthetic book",
                location: .restored(directoryID: UUID())))
        await #expect(throws: DomainValidationError.conflict) { try await registry.create(changed, at: Date()) }
        #expect(try await registry.read() == accepted.registry)
        #expect(!FileManager.default.fileExists(atPath: changed.book.directoryURL(in: fixture.disk.directory).path))
        #expect(try await fixture.registry().create(review, at: Date()) == accepted)
    }

    @Test("A second review from the same registry is stale after the first is accepted")
    func staleReviewIsRefused() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        _ = try await emptied(registry, fixture: fixture)
        let first = try await registry.prepareCreation(name: "Synthetic first book")
        let second = try await registry.prepareCreation(name: "Synthetic second book")
        let accepted = try await registry.create(first, at: Date())
        await #expect(throws: DomainValidationError.conflict) { try await registry.create(second, at: Date()) }
        #expect(try await registry.read() == accepted.registry)
        #expect(accepted.registry.books == [first.book])
        #expect(try await registry.creationReceipt(operationID: second.operationID) == nil)
        #expect(!FileManager.default.fileExists(atPath: second.book.directoryURL(in: fixture.disk.directory).path))
    }

    @Test("A save failure removes the staged book folder, keeps the registry, and allows the retry")
    func saveFailureRemovesStagedBook() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let empty = try await emptied(fixture.registry(), fixture: fixture)
        let review = try await fixture.registry().prepareCreation(name: "Synthetic interrupted book")
        let failing = try fixture.registry { stage in
            if stage == .beforeSave { throw CreationRecoveryFault.beforeSave }
        }
        await #expect(throws: CreationRecoveryFault.beforeSave) { try await failing.create(review, at: Date()) }
        #expect(!FileManager.default.fileExists(atPath: review.book.directoryURL(in: fixture.disk.directory).path))
        #expect(try await fixture.registry().read() == empty)
        #expect(try await fixture.registry().creationReceipt(operationID: review.operationID) == nil)
        let retry = try await fixture.registry().create(review, at: Date())
        #expect(retry.registry.books == [review.book])
        #expect(try await basis(of: review.book, fixture: fixture).storeID == review.book.storeID)
    }

    @Test("A lost acknowledgement keeps the accepted book and the retry returns the same receipt")
    func lostAcknowledgementKeepsAcceptedBook() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        _ = try await emptied(fixture.registry(), fixture: fixture)
        let review = try await fixture.registry().prepareCreation(name: "Synthetic unacknowledged book")
        let unknown = try fixture.registry { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw CreationRecoveryFault.lostAcknowledgement }
        }
        await #expect(throws: CreationRecoveryFault.lostAcknowledgement) {
            try await unknown.create(review, at: Date())
        }
        #expect(FileManager.default.fileExists(atPath: review.book.directoryURL(in: fixture.disk.directory).path))
        let reopened = try fixture.registry()
        let lookup = try #require(try await reopened.creationReceipt(operationID: review.operationID))
        let retry = try await reopened.create(review, at: Date())
        #expect(lookup == .accepted(retry.receipt))
        #expect(retry.receipt.book == review.book)
        #expect(try await reopened.read().books == [review.book])
    }

    @Test("A folder that already exists at the new book path blocks the creation and stays unchanged")
    func existingFolderBlocksCreation() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let empty = try await emptied(registry, fixture: fixture)
        let review = try await registry.prepareCreation(name: "Synthetic blocked book")
        let folder = review.book.directoryURL(in: fixture.disk.directory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let unrelated = folder.appending(path: "unrelated.txt")
        let sentinel = Data("Synthetic unrelated file".utf8)
        try sentinel.write(to: unrelated)
        await #expect(throws: DomainValidationError.conflict) { try await registry.create(review, at: Date()) }
        #expect(try Data(contentsOf: unrelated) == sentinel)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["unrelated.txt"])
        #expect(try await registry.read() == empty)
        #expect(try await registry.creationReceipt(operationID: review.operationID) == nil)
    }

    @Test("A synced book joins next to the current book with the space identity from iCloud")
    func syncedBookJoinsCurrentBook() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let space = SpaceID()
        let review = try await registry.prepareSyncedCreation(spaceID: space, name: "Synthetic synced book")
        #expect(review.book.spaceID == space)
        #expect(review.registry == fixture.before)
        let accepted = try await registry.create(review, at: Date())
        #expect(accepted.registry.books == fixture.before.books + [review.book])
        #expect(accepted.registry.selectedSpaceID == space)
        let joined = try SwiftDataLedgerRepository(
            storeURL: review.book.ledgerURL(in: fixture.disk.directory), spaceID: space, localOwner: fixture.owner,
            clock: Date.init)
        let read = try await joined.read(spaceID: space)
        #expect(read.ledger.accounts.isEmpty)
        #expect(read.ledger.journal.isEmpty)
        #expect(read.basis.storeID == review.book.storeID)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.source.basis.spaceID) == fixture.source)
        await #expect(throws: DomainValidationError.scopeMismatch) {
            try await registry.prepareSyncedCreation(spaceID: space, name: "Synthetic duplicate")
        }
        await #expect(throws: DomainValidationError.scopeMismatch) {
            try await registry.prepareSyncedCreation(spaceID: fixture.source.basis.spaceID, name: "Synthetic duplicate")
        }
    }

    @Test("A synced book after restore, selection, and deletion history gets fresh identities only")
    func syncedBookAfterRegistryHistory() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let firstRestore = try await registry.restore(fixture.review, at: Date())
        let firstBook = try #require(firstRestore.receipt.destinations.first?.book)
        let selection = try await registry.prepareSelection(
            spaceID: fixture.source.basis.spaceID, source: basis(of: firstBook, fixture: fixture))
        let selected = try await registry.select(selection, at: Date())
        let second = try NativeReviewedLocalRestore.prepare(
            archive: fixture.review.archive, registry: selected.registry,
            authority: .selectedBook(fixture.source.basis), names: ["Second synthetic recovered book"])
        let secondRestore = try await registry.restore(second, at: Date())
        let secondBook = try #require(secondRestore.receipt.destinations.first?.book)
        let back = try await registry.select(
            registry.prepareSelection(spaceID: firstBook.spaceID, source: basis(of: secondBook, fixture: fixture)),
            at: Date())
        #expect(back.registry.selectedSpaceID == firstBook.spaceID)
        let deletion = try await registry.prepareDeletion(
            source: basis(of: firstBook, fixture: fixture), replacementSpaceID: secondBook.spaceID)
        let deleted = try await registry.delete(deletion, at: Date())
        let reused = try await registry.prepareSyncedCreation(spaceID: firstBook.spaceID, name: "Synthetic reused")
        await #expect(throws: DomainValidationError.conflict) { try await registry.create(reused, at: Date()) }
        #expect(try await registry.read() == deleted.registry)
        let accepted = try await registry.createSyncedBook(reused, at: Date())
        #expect(accepted.registry.books == deleted.registry.books + [reused.book])
        #expect(Set(accepted.registry.books.map(\.spaceID)).count == accepted.registry.books.count)
        #expect(try await registry.creationReceipt(operationID: reused.operationID) == .accepted(accepted.receipt))
        #expect(try await basis(of: reused.book, fixture: fixture).storeID == reused.book.storeID)
        #expect(reused.book.storeID != firstBook.storeID)
        await #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try await basis(of: firstBook, fixture: fixture)
        }
    }

    private func emptied(
        _ registry: SwiftDataLocalDataRegistry, fixture: RegistryRecoveryFixture
    ) async throws -> NativeLocalRegistryRead {
        let deletion = try await registry.prepareDeletion(source: fixture.source.basis, replacementSpaceID: nil)
        return try await registry.delete(deletion, at: Date()).registry
    }

    private func basis(
        of book: NativeLocalBook, fixture: RegistryRecoveryFixture
    ) async throws -> CalculationReadBasis {
        let repository = try SwiftDataLedgerRepository(
            storeURL: book.ledgerURL(in: fixture.disk.directory), spaceID: book.spaceID, localOwner: fixture.owner,
            clock: Date.init)
        return try await repository.read(spaceID: book.spaceID).basis
    }
}

private enum CreationRecoveryFault: Error { case beforeSave, lostAcknowledgement }
