public import Foundation
public import VeyrandiCore

public struct NativeArchivedAttachment: Hashable, Sendable {
    public let attachment: NativeAttachment
    public let content: Data?
    public init(attachment: NativeAttachment, content: Data?) throws {
        if let content {
            let descriptor = attachment.attachment.descriptor
            guard UInt64(content.count) == descriptor.byteCount,
                NativeAttachmentContent.checksum(content) == descriptor.checksum
            else { throw NativeAttachmentFailure.damaged }
        }
        self.attachment = attachment
        self.content = content
    }

    public func restoring(from source: SpaceID, using restored: LedgerRestoredBook) throws -> Self {
        let owner: NativeAttachmentOwner
        switch attachment.owner {
        case .event(let id): owner = .event(try restored.reference(for: ScopedReference(spaceID: source, id: id)).id)
        case .holding(let id):
            owner = .holding(try restored.reference(for: ScopedReference(spaceID: source, id: id)).id)
        case .goal(let id): owner = .goal(try restored.reference(for: ScopedReference(spaceID: source, id: id)).id)
        case .ownedItem(let id): owner = .ownedItem(id)
        }
        let linked: ScopedReference<Attachment>?
        do {
            linked = try restored.reference(for: ScopedReference<Attachment>(spaceID: source, id: attachment.id))
        } catch DomainValidationError.missingReference {
            linked = nil
        }
        let original = attachment.attachment
        return try .init(
            attachment: .init(
                attachment: Attachment(
                    id: linked?.id ?? .init(),
                    metadata: RecordMetadata(spaceID: restored.book.spaceID, createdAt: original.metadata.createdAt),
                    descriptor: original.descriptor),
                owner: owner),
            content: content)
    }
}

extension NativeArchivedAttachment: CustomDebugStringConvertible, CustomReflectable {
    public var debugDescription: String { "<archived attachment>" }
    public var customMirror: Mirror { Mirror(self, children: ["attachment": "<redacted>"]) }
}
