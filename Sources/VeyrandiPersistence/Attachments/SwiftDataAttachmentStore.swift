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
    @Attribute(.externalStorage) var body: Data?

    init(_ value: NativeAttachment, body: Data?) {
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
    private let linked: NativeRelatedLedger
    private let gate: LedgerStoreGate
    private let spaceID: SpaceID
    private let downloader: (any NativeAttachmentDownloading)?

    public init(
        storeURL: URL, spaceID: SpaceID, storageAllowsSave: Bool = true,
        downloader: (any NativeAttachmentDownloading)? = nil, ledger: SwiftDataLedgerRepository? = nil
    ) throws {
        linked = .init(store: storeURL, ledger: ledger)
        self.downloader = downloader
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
        let (metadata, local) = try stored(attachment)
        if let local { return local }
        guard let downloader else { throw NativeAttachmentFailure.storeUnavailable }
        let body = try await downloader.download(metadata, spaceID: spaceID)
        _ = try NativeArchivedAttachment(attachment: metadata, content: body)
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let context = makeContext()
            guard let row = try row(attachment.rawValue, in: context), try value(row) == metadata else {
                throw DomainValidationError.conflict
            }
            row.body = body
            try context.save()
        }
        return body
    }

    func localContent(of attachment: EntityID<Attachment>) throws -> Data? {
        try stored(attachment).body
    }

    private func stored(_ attachment: EntityID<Attachment>) throws -> (metadata: NativeAttachment, body: Data?) {
        let (metadata, local) = try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            guard let row = try row(attachment.rawValue, in: makeContext()) else {
                throw NativeAttachmentFailure.damaged
            }
            return (try value(row), row.body)
        }
        if let local { _ = try NativeArchivedAttachment(attachment: metadata, content: local) }
        return (metadata, local)
    }

    public func add(
        _ data: Data, contentType: String, to owner: NativeAttachmentOwner, at instant: Date
    ) async throws -> NativeAttachment {
        let descriptor = try NativeAttachmentContent.descriptor(data, contentType: contentType)
        let attachment = Attachment(
            metadata: try RecordMetadata(spaceID: spaceID, createdAt: instant), descriptor: descriptor)
        let value = NativeAttachment(attachment: attachment, owner: owner)
        try linked.withBook(spaceID) { book in
            if let book, !book.attachableOwners.contains(owner) {
                throw DomainValidationError.missingReference("related ledger record")
            }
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
        if includingContent, downloader != nil {
            let metadata = try await archivedAttachments(of: owners, includingContent: false)
            let size = metadata.reduce(UInt64(0)) { $0 + $1.attachment.attachment.descriptor.byteCount }
            guard size <= UInt64(NativeBackupLimits.archiveBytes / 4 * 3) else {
                throw NativeBackupProtectionError.tooLarge
            }
            var result: [NativeArchivedAttachment] = []
            for item in metadata {
                let bytes = try await content(of: item.attachment.id)
                result.append(try .init(attachment: item.attachment, content: bytes))
            }
            return result
        }
        return try gate.criticalSection.withLock { _ in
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

extension SwiftDataAttachmentStore {
    func applyMetadata(
        _ desired: [NativeArchivedAttachment], replacing expected: [NativeArchivedAttachment],
        owners: Set<NativeAttachmentOwner>
    ) throws {
        guard desired.allSatisfy({ owners.contains($0.attachment.owner) && $0.content == nil }),
            Set(desired.map(\.attachment.id)).count == desired.count
        else { throw LedgerPersistenceError.invalidArchive }
        try linked.withBook(spaceID) { ledger in
            if let ledger, ledger.attachableOwners != owners { throw DomainValidationError.conflict }
            try gate.requireActive(spaceID: spaceID)
            let context = makeContext()
            let rows = try context.fetch(FetchDescriptor<StoredAttachment>())
            let current = try rows.map { try NativeArchivedAttachment(attachment: value($0), content: nil) }
            guard Set(current.filter { owners.contains($0.attachment.owner) }) == Set(expected) else {
                throw DomainValidationError.conflict
            }
            let retired = try Set(context.fetch(FetchDescriptor<RetiredAttachmentOwner>()).map(\.eventID))
            let wanted = Dictionary(uniqueKeysWithValues: desired.map { ($0.attachment.id.rawValue, $0.attachment) })
            let existing = Set(rows.map(\.id))
            for row in rows {
                if let match = wanted[row.id] {
                    guard try value(row) == match else { throw NativeSyncError.operationConflict }
                } else if owners.contains(try value(row).owner) {
                    context.delete(row)
                }
            }
            for (id, item) in wanted where !existing.contains(id) {
                if case .event(let event) = item.owner, retired.contains(event.rawValue) {
                    throw DomainValidationError.expired
                }
                context.insert(StoredAttachment(item, body: nil))
            }
            try Task.checkCancellation()
            try context.save()
        }
    }
}
