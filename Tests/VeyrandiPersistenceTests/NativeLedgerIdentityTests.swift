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
        let schema = LedgerRows.schema
        let configuration = ModelConfiguration(
            "LocalLedger", schema: schema, url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let header = StoredLedgerHead(spaceID: fixture.space.rawValue)
        context.insert(header)
        try LedgerRows.write(book, replacing: LedgerBook(spaceID: fixture.space), header: header, in: context)
        try context.save()
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        await #expect(throws: LedgerPersistenceError.invalidArchive) {
            try await repository.read(spaceID: fixture.space)
        }
        let preserved = try context.fetch(FetchDescriptor<StoredLedgerHead>())
        #expect(preserved.count == 1)
        #expect(try LedgerRows.read(#require(preserved.first), in: context) == book)
        #expect(try context.fetch(FetchDescriptor<StoredLocalLedgerIdentity>()).isEmpty)
    }
    @Test func emptyReadPersistsActualOwnerAndStableStoreIdentity() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "ledger.store")
        let first = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let original = try await first.read(spaceID: fixture.space)
        #expect(original.ledger.accounts.isEmpty)
        #expect(original.ledger.events.isEmpty)
        #expect(original.basis.principal == fixture.owner.id)
        #expect(original.basis.principal.rawValue != fixture.device)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let restored = try await reopened.read(spaceID: fixture.space)
        #expect(restored == original)
    }

    @Test func foreignLocalOwnerCannotReadCommitOrReplaceRetainedIdentity() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "ledger.store")
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let initialBasis = try await writer.read(spaceID: fixture.space).basis
        let accepted = try await writer.commit(fixture.setup(), expectedBasis: initialBasis, at: fixture.instant)
        let other = try LocalIdentity(displayName: "Another synthetic owner")
        let denied = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: other, clock: Date.init)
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
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let command = try fixture.setup()
        let initialBasis = try await writer.read(spaceID: fixture.space).basis
        let accepted = try await writer.commit(command, expectedBasis: initialBasis, at: fixture.instant)
        #expect(accepted.read.ledger == accepted.application.book)
        #expect(accepted.read.basis.storeGeneration == accepted.application.book.generation)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let replay = try await reopened.commit(command, expectedBasis: initialBasis, at: fixture.instant)
        #expect(replay.application.replayed)
        #expect(replay.application.result == accepted.application.result)
        #expect(replay.read == accepted.read)
    }

    @Test func appendingACommandKeepsExistingRowsAndAddsOnlyItsChanges() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "ledger.store")
        let schema = LedgerRows.schema
        let container = try ModelContainer(
            for: schema,
            configurations: [
                ModelConfiguration("LocalLedger", schema: schema, url: url, cloudKitDatabase: .none)
            ])
        func rows() throws -> [PersistentIdentifier: Data] {
            let records = try ModelContext(container).fetch(FetchDescriptor<StoredLedgerRecord>())
            return Dictionary(uniqueKeysWithValues: records.map { ($0.persistentModelID, $0.payload) })
        }
        let repo = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let setup = try await repo.commit(
            fixture.setup(), expectedBasis: repo.read(spaceID: fixture.space).basis, at: fixture.instant)
        let before = try rows()
        let result = try await repo.commit(
            fixture.command("transfer", [.event(fixture.transfer())]), expectedBasis: setup.read.basis,
            at: fixture.instant)
        let after = try rows()
        let event = try #require(result.read.ledger.events.first)
        #expect(result.read.ledger.event(id: event.id) == event)
        let records = try ModelContext(container).fetch(FetchDescriptor<StoredLedgerRecord>())
        #expect(records.filter { $0.section == "events" }.map(\.rowKey) == [event.id.rawValue.uuidString])
        #expect(
            Set(records.filter { $0.section == "journal" }.map(\.rowKey))
                == Set(result.read.ledger.journal.map { $0.command.identity.operationID.uuidString }))
        #expect(!before.isEmpty)
        #expect(after.count == before.count + 3)
        #expect(before.allSatisfy { after[$0.key] == $0.value })
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        #expect(try await reopened.read(spaceID: fixture.space) == result.read)
    }

    @Test func aReceiptStoredUnderAnotherOperationIDCannotBeRead() throws {
        let fixture = try NativeLedgerFixture()
        let schema = LedgerRows.schema
        let container = try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = ModelContext(container)
        let header = StoredLedgerHead(spaceID: fixture.space.rawValue)
        context.insert(header)
        let empty = try LedgerBook(spaceID: fixture.space)
        let book = try empty.applying(fixture.setup(), at: fixture.instant).book
        try LedgerRows.write(book, replacing: empty, header: header, in: context)
        try context.save()
        let rows = try context.fetch(FetchDescriptor<StoredLedgerRecord>())
        let receipt = try #require(rows.first { $0.section == "journal" })
        receipt.rowKey = UUID().uuidString
        try context.save()
        #expect(throws: LedgerPersistenceError.invalidArchive) { try LedgerRows.read(header, in: context) }
    }

    @Test func compressedReceiptsKeepPayloadIdentityAndRejectInvalidExpansionBounds() throws {
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let json = try JSONEncoder().encode(LedgerWireJournal(#require(book.journal.first)))
        let packed = LedgerHistoryPayload.pack(json, section: "journal")
        #expect(packed.bytes.count < json.count)
        #expect(
            try LedgerHistoryPayload.unpack(packed.bytes, expandedSize: packed.expandedSize, section: "journal") == json
        )
        for size in [packed.expandedSize - 1, Int.max] {
            #expect(throws: LedgerPersistenceError.invalidArchive) {
                try LedgerHistoryPayload.unpack(packed.bytes, expandedSize: size, section: "journal")
            }
        }
        #expect(throws: LedgerPersistenceError.invalidArchive) {
            try LedgerHistoryPayload.unpack(packed.bytes, expandedSize: packed.expandedSize, section: "accounts")
        }
    }

    private func directory() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
}

struct NativeExpiredLedgerStorageTests {
    @Test func failedSyncCleanupRetriesAndRejectsLateCopiesAfterRestart() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let obstruction = folder.appending(path: "sync")
        try Data("blocked".utf8).write(to: obstruction)
        let retirement = try #require(LedgerPayloadRetirement(attachmentsURL: nil, syncRoot: folder))
        let event = try fixture.transfer()
        let command = try fixture.command("expired", [.event(event)])
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let added = try setup.applying(command, at: fixture.instant).book
        let held = try LedgerSyncJournal.syncCommands(added, orders: nil)
        let stale = NativeSyncState(held: held)
        let id = command.identity.operationID
        let purged = try LedgerBook(
            spaceID: fixture.space, execution: .init(purgedEventIDs: [event.id], purgedOperationIDs: [id]))
        await #expect(throws: CocoaError.self) { try await retirement.retire(in: purged) }
        try FileManager.default.removeItem(at: obstruction)
        let disk = NativeSyncStateDisk(root: folder)
        try await disk.save(stale, spaceID: fixture.space)
        #expect(try await disk.read(spaceID: fixture.space)?.held == held)
        try await retirement.retire(in: purged)
        let retained = held.filter { $0.operationID != id }
        #expect(retained.count == 1)
        #expect(try await disk.read(spaceID: fixture.space)?.held == retained)
        let reopened = NativeSyncStateDisk(root: folder)
        try await reopened.save(stale, spaceID: fixture.space)
        #expect(try await reopened.read(spaceID: fixture.space)?.held == retained)
    }

    @Test func expiryRemovesStoredPayloadAndRestartCompletesAttachmentCleanup() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let ledgerURL = folder.appending(path: "ledger.sqlite")
        let attachmentURL = folder.appending(path: "attachments.sqlite")
        let instant = fixture.instant
        func handle(_ date: Date, attachments: URL? = nil) throws -> SwiftDataLedgerRepository {
            try .init(
                storeURL: ledgerURL, spaceID: fixture.space, localOwner: fixture.owner,
                attachmentsURL: attachments, clock: { date })
        }
        let writer = try handle(instant)
        let setup = try await writer.commit(
            fixture.setup(), expectedBasis: writer.read(spaceID: fixture.space).basis, at: instant)
        let transfer = try fixture.transfer()
        let note = "synthetic-expiring-content"
        let event = try LedgerEvent(
            id: transfer.id, metadata: transfer.metadata, dates: transfer.dates,
            content: .init(
                components: transfer.components, movements: transfer.movements, annotations: .init(note: note)))
        let original = try fixture.command("expiring transfer", [.event(event)])
        let added = try await writer.commit(original, expectedBasis: setup.read.basis, at: instant)
        let survivor = try fixture.transfer()
        let retained = try await writer.commit(
            fixture.command("retained transfer", [.event(survivor)]), expectedBasis: added.read.basis, at: instant)
        let files = try SwiftDataAttachmentStore(storeURL: attachmentURL, spaceID: fixture.space)
        let body = Data(note.utf8)
        let deletedFile = try await files.add(
            body, contentType: NativeAttachmentContent.jpeg, to: .event(event.id), at: instant)
        let keptBody = Data("synthetic retained content".utf8)
        let keptFile = try await files.add(
            keptBody, contentType: NativeAttachmentContent.jpeg, to: .event(survivor.id), at: instant)
        let target = LedgerEntityReference.event(.init(spaceID: fixture.space, id: event.id))
        let removal = try fixture.command(
            "move to trash", [.trashEvents([event.id])],
            identity: .init(
                payloadDigest: "move to trash", expectedRevisions: [.init(target: target, revision: .initial)]))
        let trashed = try await writer.commit(removal, expectedBasis: retained.read.basis, at: instant)
        let expiry = try #require(trashed.read.ledger.trash.first?.group.purgeAfter)
        let before = try handle(expiry.addingTimeInterval(-1), attachments: attachmentURL)
        #expect(try await before.read(spaceID: fixture.space) == trashed.read)
        #expect(try await files.content(of: deletedFile.id) == body)
        #expect(try containsPayload(body, at: ledgerURL))

        let compacted = try await handle(expiry).read(spaceID: fixture.space)
        #expect(compacted.ledger.events == [survivor])
        #expect(compacted.ledger.event(id: survivor.id) == survivor)
        #expect(compacted.ledger.event(id: event.id) == nil)
        #expect(compacted.ledger.receipt(for: original.identity.operationID) == nil)
        #expect(compacted.ledger.trash.isEmpty)
        #expect(compacted.ledger.execution.purgedEventIDs == [event.id])
        #expect(compacted.ledger.execution.purgedOperationIDs.contains(original.identity.operationID))
        #expect(try !containsPayload(body, at: ledgerURL))
        #expect(try await files.content(of: deletedFile.id) == body)
        let reopened = try handle(expiry, attachments: attachmentURL)
        #expect(try await reopened.read(spaceID: fixture.space) == compacted)
        #expect(try await before.read(spaceID: fixture.space) == compacted)
        #expect(try await files.attachments(for: .event(event.id)).isEmpty)
        await #expect(throws: NativeAttachmentFailure.damaged) { try await files.content(of: deletedFile.id) }
        await #expect(throws: DomainValidationError.expired) {
            try await files.add(body, contentType: NativeAttachmentContent.jpeg, to: .event(event.id), at: expiry)
        }
        #expect(try await files.content(of: keptFile.id) == keptBody)
        await #expect(throws: DomainValidationError.conflict) {
            try await reopened.commit(original, expectedBasis: compacted.basis, at: expiry)
        }
        let newIdentity = try fixture.command("retry under new identity", [.event(event)])
        await #expect(throws: DomainValidationError.conflict) {
            try await writer.commit(newIdentity, expectedBasis: compacted.basis, at: expiry)
        }
        #expect(try await reopened.read(spaceID: fixture.space) == compacted)
    }

    private func containsPayload(_ bytes: Data, at url: URL) throws -> Bool {
        let schema = LedgerRows.schema
        let configuration = ModelConfiguration("LocalLedger", schema: schema, url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = ModelContext(container)
        let records = try context.fetch(FetchDescriptor<StoredLedgerRecord>())
        let headers = try context.fetch(FetchDescriptor<StoredLedgerHead>())
        let content = try records.map {
            try LedgerHistoryPayload.unpack($0.payload, expandedSize: $0.expandedSize, section: $0.section)
        }
        return (content + headers.compactMap(\.syncSnapshot)).contains { $0.range(of: bytes) != nil }
    }
}
