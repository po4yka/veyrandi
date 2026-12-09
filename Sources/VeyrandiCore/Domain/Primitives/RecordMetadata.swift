public import Foundation

public enum LifecycleState: Hashable, Sendable {
    case active
    case archived
    case trashed(removedAt: Date)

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
            guard removal.timeIntervalSinceReferenceDate.isFinite, removal >= createdAt, update >= removal else {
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
