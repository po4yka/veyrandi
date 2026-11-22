public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredEntryDraft {
    @Attribute(.unique) var id: UUID
    var spaceID: UUID
    var contents: Data
    init(id: UUID, spaceID: UUID, contents: Data) { self.id = id; self.spaceID = spaceID; self.contents = contents }
}

@Model
final class StoredMessageDraftReceipt {
    @Attribute(.unique) var id: UUID
    var reviewID: UUID

    init(id: UUID, reviewID: UUID) {
        self.id = id
        self.reviewID = reviewID
    }
}

/// Draft storage has an independent lifecycle. Financial acceptance remains owned by the ledger's journal.
public actor SwiftDataEntryDraftStore: NativeMessageDraftStore {
    private let spaceID: SpaceID
    private let container: ModelContainer
    private let gate: LedgerStoreGate
    public init(storeURL: URL, spaceID: SpaceID, storageAllowsSave: Bool = true) throws {
        self.spaceID = spaceID
        let gate = LedgerStoreGate.forStore(storeURL)
        self.gate = gate
        let schema = Schema([StoredEntryDraft.self, StoredMessageDraftReceipt.self])
        let configuration = ModelConfiguration(
            "LocalEntryDrafts", schema: schema, url: storeURL,
            allowsSave: storageAllowsSave, cloudKitDatabase: .none)
        container = try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            return try ModelContainer(for: schema, configurations: [configuration])
        }
    }
    public func read(spaceID: SpaceID) async throws -> [NativeEntryDraft] {
        try require(spaceID)
        return try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let context = makeContext(), scope = spaceID.rawValue
            let descriptor = FetchDescriptor<StoredEntryDraft>(predicate: #Predicate { $0.spaceID == scope })
            return try context.fetch(descriptor).sorted { $0.id.uuidString < $1.id.uuidString }.map {
                let draft = try JSONDecoder().decode(EntryWireDraft.self, from: $0.contents).value(spaceID: spaceID)
                guard draft.id == $0.id else { throw LedgerPersistenceError.invalidArchive }
                return draft
            }
        }
    }
    public func save(_ draft: NativeEntryDraft) async throws {
        try require(draft.spaceID)
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            try Task.checkCancellation()
            let wire = EntryWireDraft(draft)
            guard try wire.value(spaceID: spaceID) == draft else { throw LedgerPersistenceError.invalidArchive }
            let bytes = try JSONEncoder().encode(wire)
            let context = makeContext()
            if let row = try record(draft.id, context: context) {
                row.contents = bytes
            } else {
                context.insert(StoredEntryDraft(id: draft.id, spaceID: spaceID.rawValue, contents: bytes))
            }
            try save(context)
        }
    }
    public func importMessage(_ requestID: UUID, drafts: [NativeEntryDraft]) async throws -> UUID? {
        guard let last = drafts.last else { return nil }
        for draft in drafts { try require(draft.spaceID) }
        return try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            try Task.checkCancellation()
            let context = makeContext()
            let receipt = FetchDescriptor<StoredMessageDraftReceipt>(predicate: #Predicate { $0.id == requestID })
            if let existing = try context.fetch(receipt).first {
                return try record(existing.reviewID, context: context)?.id
            }
            for draft in drafts {
                let wire = EntryWireDraft(draft)
                guard try wire.value(spaceID: spaceID) == draft else { throw LedgerPersistenceError.invalidArchive }
                let bytes = try JSONEncoder().encode(wire)
                context.insert(StoredEntryDraft(id: draft.id, spaceID: spaceID.rawValue, contents: bytes))
            }
            context.insert(StoredMessageDraftReceipt(id: requestID, reviewID: last.id))
            try save(context)
            return last.id
        }
    }
    public func remove(id: UUID, spaceID: SpaceID) async throws {
        try require(spaceID)
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            try Task.checkCancellation()
            let context = makeContext()
            guard let row = try record(id, context: context) else { return }
            context.delete(row)
            try save(context)
        }
    }
    private func require(_ spaceID: SpaceID) throws {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
    }
    private func makeContext() -> ModelContext {
        let context = ModelContext(container); context.autosaveEnabled = false
        return context
    }
    private func record(_ id: UUID, context: ModelContext) throws -> StoredEntryDraft? {
        let rows = try context.fetch(FetchDescriptor<StoredEntryDraft>(predicate: #Predicate { $0.id == id }))
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return nil }
        guard row.spaceID == spaceID.rawValue else { throw DomainValidationError.scopeMismatch }
        return row
    }
    private func save(_ context: ModelContext) throws {
        do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
    }
}
