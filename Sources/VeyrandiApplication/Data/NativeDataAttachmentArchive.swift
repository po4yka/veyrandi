public import Foundation
public import VeyrandiCore

/// Backup work runs on whole files in memory, so these limits keep the app inside its memory allowance.
public enum NativeBackupLimits {
    /// The encoded archive, with attachment content as Base64 text.
    public static let archiveBytes = 128 * 1024 * 1024
    /// The encrypted file. Its envelope stores the sealed archive as Base64 text.
    public static let artifactBytes = 180 * 1024 * 1024
    /// One device-only row that retains an encrypted file and its encoded archive.
    public static let retainedBytes = 320 * 1024 * 1024
}

/// One attachment of an archive. An encrypted backup holds the content; a readable file holds the descriptor only.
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

    /// The same content in a restored book, bound to the restored identity of its owner.
    public func restoring(from source: SpaceID, using restored: LedgerRestoredBook) throws -> Self {
        let owner: NativeAttachmentOwner
        switch attachment.owner {
        case .event(let id): owner = .event(try restored.reference(for: ScopedReference(spaceID: source, id: id)).id)
        case .holding(let id):
            owner = .holding(try restored.reference(for: ScopedReference(spaceID: source, id: id)).id)
        case .goal(let id): owner = .goal(try restored.reference(for: ScopedReference(spaceID: source, id: id)).id)
        }
        let linked = try? restored.reference(for: ScopedReference<Attachment>(spaceID: source, id: attachment.id))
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

extension LedgerBook {
    /// The owners that keep their identity through restore: accepted records, records in the trash, holdings
    /// and goals.
    public var attachableOwners: Set<NativeAttachmentOwner> {
        Set(
            (events.map(\.id) + trash.flatMap { $0.priorEvents.map(\.id) }).map(NativeAttachmentOwner.event)
                + capital.holdings.map { .holding($0.position.id) } + planning.goals.map { .goal($0.id) })
    }
}

extension NativeDataBookSnapshot {
    static func requireAttachments(_ attachments: [NativeArchivedAttachment], source: FinancialEngineRead) throws {
        guard Set(attachments.map(\.attachment.id)).count == attachments.count else {
            throw DomainValidationError.duplicateIdentity
        }
        let owners = source.ledger.attachableOwners
        for attachment in attachments {
            guard attachment.attachment.attachment.metadata.spaceID == source.basis.spaceID else {
                throw DomainValidationError.scopeMismatch
            }
            guard owners.contains(attachment.attachment.owner) else {
                throw DomainValidationError.missingReference("attachment record")
            }
        }
    }

    func withoutAttachmentContent() throws -> Self {
        try .init(
            source: source, connectors: connectors, inputs: inputs, importedSources: importedSources,
            attachments: attachments.map { try .init(attachment: $0.attachment, content: nil) })
    }
}

extension NativeDataArchive {
    /// The form that readable files and retained deliveries keep. The encrypted file holds the content.
    public func withoutAttachmentContent() throws -> Self {
        try .init(
            id: id, capturedAt: capturedAt, books: books.map { try $0.withoutAttachmentContent() },
            preferences: preferences,
            evidence: .init(protectedRestores: protectedRestores, deliveryHistory: deliveryHistory))
    }

    /// Restore loses nothing: an archive that lists an attachment without its content stops before any write.
    public func requireAttachmentContent() throws {
        guard books.allSatisfy({ $0.attachments.allSatisfy { $0.content != nil } }) else {
            throw NativeBackupProtectionError.incompleteAttachments
        }
    }
}
