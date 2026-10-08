import Foundation

public enum LifecycleState: Hashable, Sendable {
    case active
    case archived
    case trashed(removedAt: Date)

    /// How long a trashed record stays recoverable before it may be purged.
    public static let recoveryWindow: TimeInterval = 30 * 24 * 60 * 60

    public var hasFinancialEffect: Bool {
        if case .trashed = self { return false }
        return true
    }

    public var isActive: Bool {
        if case .active = self { return true }
        return false
    }
}

public struct RecordMetadata: Hashable, Sendable {
    public let spaceID: SpaceID
    public let revision: Revision
    public let createdAt: Date
    public let updatedAt: Date
    public let state: LifecycleState

    public init(
        spaceID: SpaceID, revision: Revision = .initial, createdAt: Date = Date(),
        updatedAt: Date? = nil, state: LifecycleState = .active
    ) throws {
        let update = updatedAt ?? createdAt
        guard createdAt.timeIntervalSinceReferenceDate.isFinite,
            update.timeIntervalSinceReferenceDate.isFinite, update >= createdAt
        else { throw DomainValidationError.invalidValue("record timestamps") }
        if case .trashed(let removal) = state {
            // Known gap (design.md, F8): a stricter rule would also require updatedAt >= removal
            // once the Ledger fixtures set removal times consistently.
            guard removal.timeIntervalSinceReferenceDate.isFinite, removal >= createdAt else {
                throw DomainValidationError.invalidValue("removal timestamp")
            }
        }
        self.spaceID = spaceID
        self.revision = revision
        self.createdAt = createdAt
        self.updatedAt = update
        self.state = state
    }

    public func require(spaceID: SpaceID) throws {
        guard self.spaceID == spaceID else { throw DomainValidationError.scopeMismatch }
    }
}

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
