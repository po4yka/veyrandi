import Foundation

public enum SpaceMode: Hashable, Sendable {
    case privateBook
    case sharedBook
}

public struct Space: Hashable, Sendable, DomainEntity {
    public static let stableTag = "Space"
    public let id: SpaceID
    public let name: String
    public let mode: SpaceMode
    public let ownerID: EntityID<LocalIdentity>
    public let revision: Revision

    public init(
        id: SpaceID = .init(), name: String, mode: SpaceMode = .privateBook,
        ownerID: EntityID<LocalIdentity>, revision: Revision = .initial
    ) throws {
        guard let label = DomainText.label(name, maximumLength: 100) else {
            throw DomainValidationError.invalidValue("space name")
        }
        self.id = id
        self.name = label
        self.mode = mode
        self.ownerID = ownerID
        self.revision = revision
    }
}

public struct LocalIdentity: Hashable, DomainEntity {
    public static let stableTag = "LocalIdentity"
    public let id: EntityID<Self>
    public let displayName: String

    public init(id: EntityID<Self> = .init(), displayName: String) throws {
        guard !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("identity name")
        }
        self.id = id
        self.displayName = displayName
    }
}

public struct AccessRevision: Hashable, Sendable {
    public let spaceID: SpaceID
    public let generation: Revision

    public init(spaceID: SpaceID, generation: Revision) {
        self.spaceID = spaceID
        self.generation = generation
    }
}

public enum SpacePermission: String, Hashable, Sendable, CaseIterable {
    case read, create, edit, delete, restoreEvent, invite, export, restore
}
