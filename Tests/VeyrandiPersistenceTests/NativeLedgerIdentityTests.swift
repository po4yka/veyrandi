import Foundation
import SwiftData
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiPersistence

struct NativeLedgerIdentityTests {
    @Test func headerlessCurrentFormatPayloadIsRejectedWithoutAssigningAnotherOwner() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "ledger.store")
        let schema = Schema([StoredLedgerSnapshot.self, StoredLocalLedgerIdentity.self])
        let configuration = ModelConfiguration(
            "LocalLedger", schema: schema, url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let encoded = try LedgerArchive.encode(book)
        context.insert(StoredLedgerSnapshot(spaceID: fixture.space.rawValue, contents: encoded))
        try context.save()
        let repository = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        await #expect(throws: LedgerPersistenceError.invalidArchive) {
            try await repository.read(spaceID: fixture.space)
        }
        let preserved = try context.fetch(FetchDescriptor<StoredLedgerSnapshot>())
        #expect(preserved.count == 1)
        #expect(preserved.first?.contents == encoded)
        #expect(try context.fetch(FetchDescriptor<StoredLocalLedgerIdentity>()).isEmpty)
    }
    @Test func emptyReadPersistsActualOwnerAndStableStoreIdentity() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "ledger.store")
        let first = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        let original = try await first.read(spaceID: fixture.space)
        #expect(original.ledger.accounts.isEmpty)
        #expect(original.ledger.events.isEmpty)
        #expect(original.basis.principal == fixture.owner.id)
        #expect(original.basis.principal.rawValue != fixture.device)
        let reopened = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        let restored = try await reopened.read(spaceID: fixture.space)
        #expect(restored == original)
    }

    @Test func foreignLocalOwnerCannotReadCommitOrReplaceRetainedIdentity() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "ledger.store")
        let writer = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        let initialBasis = try await writer.read(spaceID: fixture.space).basis
        let accepted = try await writer.commit(fixture.setup(), expectedBasis: initialBasis, at: fixture.instant)
        let other = try LocalIdentity(displayName: "Another synthetic owner")
        let denied = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: other)
        await #expect(throws: DomainValidationError.invalidState("local ledger owner mismatch")) {
            try await denied.read(spaceID: fixture.space)
        }
        await #expect(throws: DomainValidationError.invalidState("local ledger owner mismatch")) {
            try await denied.commit(
                fixture.command("transfer", [.event(fixture.transfer())]),
                expectedBasis: accepted.read.basis, at: fixture.instant)
        }
        #expect(try await writer.read(spaceID: fixture.space) == accepted.read)
    }

    @Test func acceptanceAndReplayCarryOneDurableHeaderAndLedgerGeneration() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "ledger.store")
        let writer = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        let command = try fixture.setup()
        let initialBasis = try await writer.read(spaceID: fixture.space).basis
        let accepted = try await writer.commit(command, expectedBasis: initialBasis, at: fixture.instant)
        #expect(accepted.read.ledger == accepted.application.book)
        #expect(accepted.read.basis.storeGeneration == accepted.application.book.generation)
        let reopened = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        let replay = try await reopened.commit(command, expectedBasis: initialBasis, at: fixture.instant)
        #expect(replay.application.replayed)
        #expect(replay.application.result == accepted.application.result)
        #expect(replay.read == accepted.read)
    }

    private func directory() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
}
