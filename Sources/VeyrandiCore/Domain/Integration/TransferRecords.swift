import Foundation

public enum RecordFamily: Hashable, Sendable, CaseIterable {
    case ledger, planning, capital, life, access, settings, analysis, attachments, sourceEvidence, audit
}

public struct CoverageManifest: Hashable, Sendable {
    public let spaces: Set<SpaceID>
    public let families: Set<RecordFamily>
    /// Drafts are a subset of the source evidence family, so this flag needs that family.
    public let includesDrafts: Bool
    public let excludedReferences: Set<EntityPointer>
    /// Attachments are covered exactly when the attachments family is listed.
    public var includesAttachments: Bool { families.contains(.attachments) }

    public init(
        spaces: Set<SpaceID>, families: Set<RecordFamily>, includesDrafts: Bool = false,
        excludedReferences: Set<EntityPointer> = []
    ) throws {
        guard !spaces.isEmpty, !families.isEmpty else { throw DomainValidationError.invalidValue("empty coverage") }
        guard !includesDrafts || families.contains(.sourceEvidence) else {
            throw DomainValidationError.invalidValue("drafts need the source evidence family")
        }
        for reference in excludedReferences {
            guard spaces.contains(reference.spaceID) else { throw DomainValidationError.scopeMismatch }
        }
        self.spaces = spaces
        self.families = families
        self.includesDrafts = includesDrafts
        self.excludedReferences = excludedReferences
    }
}

public enum ExportPurpose: Hashable, Sendable {
    case report, selectedRecords, fullBackup
}

public enum ExportDestination: Hashable, Sendable {
    case localFile, provider(EntityID<ProviderProfile>), manualHandoff
}

public enum TransferState: Hashable, Sendable {
    case preparing, ready, delivering, complete, partial, failed, cancelled, unknown
}

public struct ExportJob: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let manifest: CoverageManifest
    public let definition: ExportDefinition
    public let state: TransferState

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, manifest: CoverageManifest,
        definition: ExportDefinition, state: TransferState = .preparing
    ) throws {
        guard manifest.spaces.contains(metadata.spaceID) else { throw DomainValidationError.scopeMismatch }
        self.id = id
        self.metadata = metadata
        self.manifest = manifest
        self.definition = definition
        self.state = state
    }
}

public struct ExportDefinition: Hashable, Sendable {
    public let requestID: UUID
    public let purpose: ExportPurpose
    public let destination: ExportDestination
    public let formatID: String

    public init(
        requestID: UUID = UUID(), purpose: ExportPurpose, destination: ExportDestination, formatID: String
    ) throws {
        guard !formatID.isEmpty else { throw DomainValidationError.invalidValue("export format") }
        self.requestID = requestID
        self.purpose = purpose
        self.destination = destination
        self.formatID = formatID
    }
}

public struct EncryptedArchiveDescriptor: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let manifest: CoverageManifest
    public let formatID: String
    public let payload: ProtectedPayload
    public let createdAt: Date

    public init(
        id: EntityID<Self> = .init(), manifest: CoverageManifest, formatID: String,
        payload: ProtectedPayload, createdAt: Date
    ) throws {
        try IntegrationValidation.requireFinite(createdAt, field: "archive creation instant")
        guard !formatID.isEmpty else { throw DomainValidationError.invalidValue("archive format") }
        self.id = id
        self.manifest = manifest
        self.formatID = formatID
        self.payload = payload
        self.createdAt = createdAt
    }
}

public enum RestoreMode: Hashable, Sendable {
    case newSpace, replaceReviewedSpace, reviewedMerge
}

public struct RestoreSelection: Hashable, Sendable {
    public let sourceToDestination: [SpaceID: SpaceID]
    public let references: Set<EntityPointer>

    public init(sourceToDestination: [SpaceID: SpaceID], references: Set<EntityPointer>) throws {
        guard !sourceToDestination.isEmpty else { throw DomainValidationError.invalidValue("empty restore mapping") }
        for reference in references {
            guard sourceToDestination[reference.spaceID] != nil else {
                throw DomainValidationError.missingReference("restore source space")
            }
        }
        self.sourceToDestination = sourceToDestination
        self.references = references
    }
}

public struct RestoreReview: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let archive: EntityID<EncryptedArchiveDescriptor>
    public let mode: RestoreMode
    public let selection: RestoreSelection

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, archive: EntityID<EncryptedArchiveDescriptor>,
        mode: RestoreMode, selection: RestoreSelection
    ) throws {
        guard selection.sourceToDestination.values.allSatisfy({ $0 == metadata.spaceID }) else {
            throw DomainValidationError.scopeMismatch
        }
        guard mode != .newSpace || selection.sourceToDestination[metadata.spaceID] == nil else {
            throw DomainValidationError.invalidState("new-space restore reuses source space")
        }
        self.id = id
        self.metadata = metadata
        self.archive = archive
        self.mode = mode
        self.selection = selection
    }

    public func validate(archive descriptor: EncryptedArchiveDescriptor) throws {
        guard descriptor.id == archive else { throw DomainValidationError.missingReference("restore archive") }
        guard Set(selection.sourceToDestination.keys).isSubset(of: descriptor.manifest.spaces),
            selection.references.isDisjoint(with: descriptor.manifest.excludedReferences)
        else {
            throw DomainValidationError.scopeMismatch
        }
        for reference in selection.references {
            guard !reference.isNonRestorableTarget,
                descriptor.manifest.families.contains(where: { $0.contains(reference) }),
                !reference.isTarget(Draft.self) || descriptor.manifest.includesDrafts
            else { throw DomainValidationError.scopeMismatch }
        }
    }

}
