import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeCatalogRepositoryTests {
    @Test func categoryAndTagEditsSurviveRestartReplayFailureAndNewSpaceRestore() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("catalog.store")
        let store = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let initial = try await store.read(spaceID: fixture.space)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let category = try VeyrandiCore.Category(metadata: metadata, name: "Food", color: .housing)
        let command = try NativeCatalogPreparation.prepare(
            .category(category), read: initial, deviceID: fixture.device, at: fixture.instant, operationID: UUID())
        let created = try await store.commit(command, expectedBasis: initial.basis, at: fixture.instant)
        let tag = try Tag(metadata: metadata, name: "Work")
        let tagCommand = try NativeCatalogPreparation.prepare(
            .tag(tag), read: created.read, deviceID: fixture.device, at: fixture.instant, operationID: UUID())
        let denied = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, storageAllowsSave: false, clock: Date.init
        )
        await #expect(throws: (any Error).self) {
            try await denied.commit(tagCommand, expectedBasis: created.read.basis, at: fixture.instant)
        }
        #expect(try await store.read(spaceID: fixture.space) == created.read)
        let accepted = try await store.commit(tagCommand, expectedBasis: created.read.basis, at: fixture.instant)
        let replay = try await store.commit(tagCommand, expectedBasis: created.read.basis, at: fixture.instant)
        #expect(replay.application.replayed)
        #expect(replay.read == accepted.read)
        let instant = fixture.instant.addingTimeInterval(1)
        let archived = try Tag(
            id: tag.id,
            metadata: .init(
                spaceID: fixture.space, createdAt: fixture.instant, updatedAt: instant,
                state: .archived), name: "Reviewed work")
        let edit = try NativeCatalogPreparation.prepare(
            .tag(archived), read: accepted.read, deviceID: fixture.device, at: instant, operationID: UUID())
        let edited = try await store.commit(edit, expectedBasis: accepted.read.basis, at: instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        #expect(try await reopened.read(spaceID: fixture.space) == edited.read)
        #expect(edited.read.ledger.catalog.tags.first?.name == "Reviewed work")
        #expect(edited.read.ledger.catalog.tags.first?.metadata.state == .archived)
        #expect(edited.read.ledger.events.isEmpty)
        let restored = try LedgerRestore.rebuild(edited.read.ledger, destination: SpaceID())
        #expect(restored.book.catalog.tags.first?.name == "Reviewed work")
        #expect(restored.book.catalog.tags.first?.id != tag.id)
        #expect(
            try LedgerArchive.decode(LedgerArchive.encode(restored.book), spaceID: restored.book.spaceID)
                == restored.book)
        let currentTag = try #require(edited.read.ledger.catalog.tags.first)
        let restoredTag = try Tag(
            id: currentTag.id,
            metadata: .init(
                spaceID: fixture.space, revision: currentTag.metadata.revision,
                createdAt: fixture.instant, updatedAt: instant, state: .active), name: currentTag.name)
        let restore = try NativeCatalogPreparation.prepare(
            .tag(restoredTag), read: edited.read, deviceID: fixture.device, at: instant, operationID: UUID())
        let active = try await store.commit(restore, expectedBasis: edited.read.basis, at: instant)
        #expect(active.read.ledger.catalog.tags.first?.metadata.state == .active)
        #expect(active.read.ledger.catalog.tags.first?.id == tag.id)
        let staleTag = try Tag(metadata: metadata, name: "Later")
        let stale = try NativeCatalogPreparation.prepare(
            .tag(staleTag), read: edited.read, deviceID: fixture.device, at: instant, operationID: UUID())
        await #expect(throws: DomainValidationError.conflict) {
            try await store.commit(stale, expectedBasis: edited.read.basis, at: instant)
        }
        #expect(try await store.read(spaceID: fixture.space) == active.read)
    }
}
