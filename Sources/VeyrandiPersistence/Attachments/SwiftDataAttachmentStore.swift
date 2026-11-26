public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredAttachment {
    @Attribute(.unique) var id: UUID
    var ownerKind: String
    var ownerID: UUID
    var blobReference: String
    var contentType: String
    var byteCount: Int
    var checksum: String
    var createdAt: Date
    @Attribute(.externalStorage) var body: Data

    init(_ value: NativeAttachment, body: Data) {
        id = value.attachment.id.rawValue; ownerKind = value.owner.kind; ownerID = value.owner.rawID
        blobReference = value.attachment.descriptor.blobReference
        contentType = value.attachment.descriptor.contentType
        byteCount = Int(value.attachment.descriptor.byteCount); checksum = value.attachment.descriptor.checksum
        createdAt = value.attachment.metadata.createdAt; self.body = body
    }
}

@Model
final class RetiredAttachmentOwner {
    @Attribute(.unique) var eventID: UUID

    init(_ eventID: UUID) { self.eventID = eventID }
}

public actor SwiftDataAttachmentStore: NativeAttachmentStore, NativeAttachmentArchiveReading {
    private let container: ModelContainer
    private let gate: LedgerStoreGate
    private let spaceID: SpaceID

    public init(storeURL: URL, spaceID: SpaceID, storageAllowsSave: Bool = true) throws {
        gate = LedgerStoreGate.forStore(storeURL)
        self.spaceID = spaceID
        let schema = Schema([StoredAttachment.self, RetiredAttachmentOwner.self])
        let gate = gate
        container = try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            if storageAllowsSave {
                try NativeBookDirectory.create(storeURL, withParents: true)
            }
            guard try storeURL.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink != true else {
                throw DomainValidationError.scopeMismatch
            }
            let database = storeURL.appending(path: "attachments.sqlite")
            let configuration = ModelConfiguration(
                "Attachments", schema: schema, url: database,
                allowsSave: storageAllowsSave, cloudKitDatabase: .none)
            let opened = try ModelContainer(for: schema, configurations: [configuration])
            if storageAllowsSave { try NativeBookDirectory.protectSQLite(at: database) }
            return opened
        }
    }

    public func attachments(for owner: NativeAttachmentOwner) async throws -> [NativeAttachment] {
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let id = owner.rawID, kind = owner.kind
            var descriptor = FetchDescriptor<StoredAttachment>(
                predicate: #Predicate { $0.ownerID == id && $0.ownerKind == kind },
                sortBy: [SortDescriptor(\.createdAt)])
            descriptor.propertiesToFetch = Self.metadataProperties
            let rows = try makeContext().fetch(descriptor)
            return try rows.map(value)
        }
    }

    public func content(of attachment: EntityID<Attachment>) async throws -> Data {
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            guard let row = try row(attachment.rawValue, in: makeContext()),
                row.body.count == row.byteCount, NativeAttachmentContent.checksum(row.body) == row.checksum
            else { throw NativeAttachmentFailure.damaged }
            return row.body
        }
    }

    public func add(
        _ data: Data, contentType: String, to owner: NativeAttachmentOwner, at instant: Date
    ) async throws -> NativeAttachment {
        let descriptor = try NativeAttachmentContent.descriptor(data, contentType: contentType)
        let attachment = Attachment(
            metadata: try RecordMetadata(spaceID: spaceID, createdAt: instant), descriptor: descriptor)
        let value = NativeAttachment(attachment: attachment, owner: owner)
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let context = makeContext()
            if case .event(let event) = owner {
                let id = event.rawValue
                let retired = FetchDescriptor<RetiredAttachmentOwner>(predicate: #Predicate { $0.eventID == id })
                guard try context.fetchCount(retired) == 0 else { throw DomainValidationError.expired }
            }
            context.insert(StoredAttachment(value, body: data))
            do { try context.save() } catch { context.rollback(); throw NativeAttachmentFailure.storeUnavailable }
        }
        return value
    }

    func retireEvents(_ events: Set<EntityID<LedgerEvent>>) throws {
        guard !events.isEmpty else { return }
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let context = makeContext()
            let retired = try Set(context.fetch(FetchDescriptor<RetiredAttachmentOwner>()).map(\.eventID))
            for event in events where !retired.contains(event.rawValue) {
                let id = event.rawValue
                try context.delete(
                    model: StoredAttachment.self, where: #Predicate { $0.ownerKind == "event" && $0.ownerID == id })
                context.insert(RetiredAttachmentOwner(id))
            }
            if context.hasChanges { try context.save() }
        }
    }

    public func remove(_ attachment: EntityID<Attachment>) async throws {
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let context = makeContext()
            guard let row = try row(attachment.rawValue, in: context) else { return }
            context.delete(row)
            do { try context.save() } catch { context.rollback(); throw NativeAttachmentFailure.storeUnavailable }
        }
    }

    public func archivedAttachments(
        of owners: Set<NativeAttachmentOwner>, includingContent: Bool
    ) async throws -> [NativeArchivedAttachment] {
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            var descriptor = FetchDescriptor<StoredAttachment>()
            descriptor.propertiesToFetch = Self.metadataProperties
            let rows = try makeContext().fetch(descriptor)
                .filter { row in try owners.contains(NativeAttachmentOwner(kind: row.ownerKind, id: row.ownerID)) }
                .sorted { $0.id.uuidString < $1.id.uuidString }
            guard !includingContent || rows.reduce(0, { $0 + $1.byteCount }) / 3 * 4 <= NativeBackupLimits.archiveBytes
            else { throw NativeBackupProtectionError.tooLarge }
            return try rows.map { try .init(attachment: value($0), content: includingContent ? $0.body : nil) }
        }
    }

    static func install(_ attachments: [NativeArchivedAttachment], storeURL: URL, spaceID: SpaceID) throws {
        let store = try SwiftDataAttachmentStore(storeURL: storeURL, spaceID: spaceID)
        try store.gate.criticalSection.withLock { _ in
            let context = store.makeContext()
            guard try context.fetchCount(FetchDescriptor<StoredAttachment>()) == 0 else {
                throw DomainValidationError.conflict
            }
            for attachment in attachments {
                guard let content = attachment.content else {
                    throw NativeBackupProtectionError.incompleteAttachments
                }
                context.insert(StoredAttachment(attachment.attachment, body: content))
            }
            try Task.checkCancellation()
            try context.save()
            let written = try store.makeContext().fetch(FetchDescriptor<StoredAttachment>())
                .map { try NativeArchivedAttachment(attachment: store.value($0), content: $0.body) }
            guard Set(written) == Set(attachments), written.count == attachments.count else {
                throw LedgerPersistenceError.invalidArchive
            }
        }
    }

    private static var metadataProperties: [PartialKeyPath<StoredAttachment>] {
        [\.id, \.ownerKind, \.ownerID, \.blobReference, \.contentType, \.byteCount, \.checksum, \.createdAt]
    }

    nonisolated private func makeContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    private func row(_ id: UUID, in context: ModelContext) throws -> StoredAttachment? {
        try context.fetch(FetchDescriptor<StoredAttachment>(predicate: #Predicate { $0.id == id })).first
    }

    nonisolated private func value(_ row: StoredAttachment) throws -> NativeAttachment {
        let descriptor = try AttachmentDescriptor(
            blobReference: row.blobReference, contentType: row.contentType, byteCount: UInt64(row.byteCount),
            checksum: row.checksum)
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: row.createdAt)
        return .init(
            attachment: Attachment(id: .init(row.id), metadata: metadata, descriptor: descriptor),
            owner: try NativeAttachmentOwner(kind: row.ownerKind, id: row.ownerID))
    }
}
