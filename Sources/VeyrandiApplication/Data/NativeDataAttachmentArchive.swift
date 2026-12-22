public import VeyrandiCore

public enum NativeBackupLimits {
    public static let archiveBytes = 128 * 1024 * 1024
    public static let artifactBytes = 180 * 1024 * 1024
    public static let retainedBytes = 320 * 1024 * 1024
}

extension LedgerBook {
    public var attachableOwners: Set<NativeAttachmentOwner> {
        Set(
            (events.map(\.id) + trash.flatMap { $0.priorEvents.map(\.id) }).map(NativeAttachmentOwner.event)
                + capital.holdings.map { .holding($0.position.id) } + planning.goals.map { .goal($0.id) })
    }
}

extension NativeLifeBook {
    public var attachableOwners: Set<NativeAttachmentOwner> {
        Set(ownedItems.map { .ownedItem($0.id) })
    }
}

extension NativeDataBookSnapshot {
    static func requireAttachments(
        _ attachments: [NativeArchivedAttachment], source: FinancialEngineRead, life: NativeLifeBook
    ) throws {
        guard Set(attachments.map(\.attachment.id)).count == attachments.count else {
            throw DomainValidationError.duplicateIdentity
        }
        let owners = source.ledger.attachableOwners.union(life.attachableOwners)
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
    public func withoutAttachmentContent() throws -> Self {
        try .init(
            id: id, capturedAt: capturedAt, books: books.map { try $0.withoutAttachmentContent() },
            preferences: preferences,
            evidence: .init(protectedRestores: protectedRestores, deliveryHistory: deliveryHistory))
    }

    public func requireAttachmentContent() throws {
        guard books.allSatisfy({ $0.attachments.allSatisfy { $0.content != nil } }) else {
            throw NativeBackupProtectionError.incompleteAttachments
        }
    }
}
