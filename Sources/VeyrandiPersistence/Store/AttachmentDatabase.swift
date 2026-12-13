import Foundation
import SwiftData
import VeyrandiApplication
import VeyrandiCore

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

struct AttachmentDatabase: Sendable {
    private let container: ModelContainer
    private let gate: LedgerStoreGate
    private let spaceID: SpaceID

    init(storeURL: URL, spaceID: SpaceID, storageAllowsSave: Bool = true) throws {
        gate = LedgerStoreGate.forStore(storeURL)
        self.spaceID = spaceID
        let schema = Schema([StoredAttachment.self, RetiredAttachmentOwner.self])
        let gate = gate
        container = try gate.withLock {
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

    func retireEvents(_ events: Set<EntityID<LedgerEvent>>) throws {
        guard !events.isEmpty else { return }
        try gate.withLock {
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

    func makeContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

}
