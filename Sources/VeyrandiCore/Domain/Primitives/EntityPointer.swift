public import Foundation

public protocol DomainEntity: Sendable {
    static var stableTag: String { get }
}

public struct EntityPointer: Hashable, Sendable {
    public let spaceID: SpaceID
    public let rawValue: UUID
    public let stableTag: String
    private let typeIdentity: ObjectIdentifier

    public init<Entity: DomainEntity>(_ reference: ScopedReference<Entity>) {
        spaceID = reference.spaceID
        rawValue = reference.id.rawValue
        stableTag = Entity.stableTag
        typeIdentity = ObjectIdentifier(Entity.self)
    }

    public func require(spaceID: SpaceID) throws {
        guard self.spaceID == spaceID else { throw DomainValidationError.scopeMismatch }
    }

    public func isTarget<Entity: DomainEntity>(_ type: Entity.Type) -> Bool {
        typeIdentity == ObjectIdentifier(type)
    }

    public func matches<Entity: DomainEntity>(reference: ScopedReference<Entity>) -> Bool {
        spaceID == reference.spaceID && rawValue == reference.id.rawValue
            && typeIdentity == ObjectIdentifier(Entity.self)
    }
}
