import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeDataAttachmentWire: Codable {
    let id: UUID
    let ownerKind: String
    let ownerID: UUID
    let blobReference: String
    let contentType: String
    let byteCount: UInt64
    let checksum: String
    let createdAt: Date
    let content: Data?
    init(_ value: NativeArchivedAttachment) {
        let attachment = value.attachment.attachment
        id = attachment.id.rawValue; ownerKind = value.attachment.owner.kind
        ownerID = value.attachment.owner.rawID
        blobReference = attachment.descriptor.blobReference; contentType = attachment.descriptor.contentType
        byteCount = attachment.descriptor.byteCount; checksum = attachment.descriptor.checksum
        createdAt = attachment.metadata.createdAt; content = value.content
    }
    func value(spaceID: SpaceID) throws -> NativeArchivedAttachment {
        try .init(
            attachment: .init(
                attachment: Attachment(
                    id: .init(id), metadata: RecordMetadata(spaceID: spaceID, createdAt: createdAt),
                    descriptor: AttachmentDescriptor(
                        blobReference: blobReference, contentType: contentType, byteCount: byteCount,
                        checksum: checksum)),
                owner: NativeAttachmentOwner(kind: ownerKind, id: ownerID)),
            content: content)
    }
}
