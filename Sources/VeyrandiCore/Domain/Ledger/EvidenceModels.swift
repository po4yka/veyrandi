public import Foundation

public enum EvidenceSourceKind: String, Hashable, Sendable { case manual, file, bank, receipt, document, automation }
public enum EvidenceStatus: String, Hashable, Sendable { case observed, pending, settled, reversed, removed }

public struct ExternalEvidenceIdentity: Hashable, Sendable {
    public let sourceID: String
    public let sourceAccountID: String
    public let externalID: String
    public let externalRevision: String?
    public init(sourceID: String, sourceAccountID: String, externalID: String, externalRevision: String? = nil) throws {
        guard let source = DomainText.label(sourceID, maximumLength: 256),
            let account = DomainText.label(sourceAccountID, maximumLength: 256),
            let external = DomainText.label(externalID, maximumLength: 256)
        else { throw DomainValidationError.invalidValue("external evidence identity") }
        self.sourceID = source
        self.sourceAccountID = account
        self.externalID = external
        self.externalRevision = externalRevision.flatMap { DomainText.label($0, maximumLength: 256) }
    }
}

public struct EvidenceDateRoles: Hashable, Sendable {
    public let financialDate: FinancialDate?
    public let event: CapturedLocalEvent?
    public let sourceLocalDate: FinancialDate?
    public let bank: BankDateRoles
    public init(
        financialDate: FinancialDate? = nil, event: CapturedLocalEvent? = nil,
        sourceLocalDate: FinancialDate? = nil, bank: BankDateRoles = .init()
    ) {
        self.financialDate = financialDate
        self.event = event
        self.sourceLocalDate = sourceLocalDate
        self.bank = bank
    }
}

public struct EvidenceObservation: Hashable, Sendable {
    public let status: EvidenceStatus
    public let amount: Money?
    public let dates: EvidenceDateRoles?
    public let observedAt: Date
    public let provenance: String
    public init(
        status: EvidenceStatus, amount: Money? = nil, dates: EvidenceDateRoles? = nil,
        observedAt: Date, provenance: String
    ) throws {
        try amount?.requireEntryPrecision()
        guard observedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("observation time")
        }
        guard let provenance = DomainText.label(provenance, maximumLength: 512) else {
            throw DomainValidationError.invalidValue("evidence provenance")
        }
        self.status = status
        self.amount = amount
        self.dates = dates
        self.observedAt = observedAt
        self.provenance = provenance
    }
}

public struct SourceEvidence: Hashable, DomainEntity {
    public static let stableTag = "SourceEvidence"
    public let id: EntityID<SourceEvidence>
    public let metadata: RecordMetadata
    public let kind: EvidenceSourceKind
    public let externalIdentity: ExternalEvidenceIdentity?
    public let observation: EvidenceObservation
    public init(
        id: EntityID<SourceEvidence> = .init(), metadata: RecordMetadata,
        kind: EvidenceSourceKind, externalIdentity: ExternalEvidenceIdentity? = nil,
        observation: EvidenceObservation
    ) throws {
        guard kind != .manual || externalIdentity == nil else {
            throw DomainValidationError.invalidValue("manual evidence identity")
        }
        self.id = id
        self.metadata = metadata
        self.kind = kind
        self.externalIdentity = externalIdentity
        self.observation = observation
    }
}

public enum EvidenceRelation: String, Hashable, Sendable { case original, supporting, correction, settlement, reversal }

public struct EvidenceLink: Hashable, Sendable {
    public let evidence: ScopedReference<SourceEvidence>
    public let target: ClassificationTarget
    public let relation: EvidenceRelation
    public init(
        evidence: ScopedReference<SourceEvidence>, target: ClassificationTarget, relation: EvidenceRelation
    ) throws {
        try evidence.require(spaceID: target.spaceID)
        self.evidence = evidence
        self.target = target
        self.relation = relation
    }

    /// Checks that each evidence, target and relation triple is linked once.
    public static func validateUnique(_ links: [EvidenceLink]) throws {
        guard Set(links).count == links.count else {
            throw DomainValidationError.invalidValue("duplicate evidence link")
        }
    }
}

public enum AttachmentRetention: Hashable, Sendable { case retained, expiresAt(Date), removed }

public struct AttachmentDescriptor: Hashable, Sendable {
    public let blobReference: String
    public let contentType: String
    public let byteCount: UInt64
    public let checksum: String
    public let retention: AttachmentRetention
    public init(
        blobReference: String, contentType: String, byteCount: UInt64,
        checksum: String, retention: AttachmentRetention = .retained
    ) throws {
        guard Self.isValid(blobReference: blobReference, contentType: contentType, checksum: checksum),
            byteCount > 0, Self.hasFiniteExpiry(retention)
        else { throw DomainValidationError.invalidValue("attachment descriptor") }
        self.blobReference = blobReference
        self.contentType = contentType
        self.byteCount = byteCount
        self.checksum = checksum
        self.retention = retention
    }

    /// Opaque reference of 1 to 128 ASCII letters, digits, hyphens and underscores; lowercase `type/subtype`
    /// media type; SHA-256 checksum as 64 lowercase hex digits.
    private static func isValid(blobReference: String, contentType: String, checksum: String) -> Bool {
        let lower = Set("abcdefghijklmnopqrstuvwxyz0123456789")
        let referenceCharacters = lower.union("ABCDEFGHIJKLMNOPQRSTUVWXYZ-_")
        let mediaCharacters = lower.union("!#$&^_.+-")
        let parts = contentType.split(separator: "/", omittingEmptySubsequences: false)
        return (1...128).contains(blobReference.count) && blobReference.allSatisfy(referenceCharacters.contains)
            && parts.count == 2
            && parts.allSatisfy { $0.first.map(lower.contains) == true && $0.allSatisfy(mediaCharacters.contains) }
            && checksum.count == 64 && checksum.allSatisfy("0123456789abcdef".contains)
    }

    private static func hasFiniteExpiry(_ retention: AttachmentRetention) -> Bool {
        if case .expiresAt(let date) = retention { return date.timeIntervalSinceReferenceDate.isFinite }
        return true
    }
}

public struct Attachment: Hashable, DomainEntity {
    public static let stableTag = "Attachment"
    public let id: EntityID<Attachment>
    public let metadata: RecordMetadata
    public let descriptor: AttachmentDescriptor
    public init(id: EntityID<Attachment> = .init(), metadata: RecordMetadata, descriptor: AttachmentDescriptor) {
        self.id = id
        self.metadata = metadata
        self.descriptor = descriptor
    }
}

public struct AttachmentLink: Hashable, Sendable {
    public let attachment: ScopedReference<Attachment>
    public let target: ClassificationTarget
    public init(attachment: ScopedReference<Attachment>, target: ClassificationTarget) throws {
        try attachment.require(spaceID: target.spaceID)
        self.attachment = attachment
        self.target = target
    }

    /// Checks that each attachment and target pair is linked once.
    public static func validateUnique(_ links: [AttachmentLink]) throws {
        guard Set(links).count == links.count else {
            throw DomainValidationError.invalidValue("duplicate attachment link")
        }
    }
}
