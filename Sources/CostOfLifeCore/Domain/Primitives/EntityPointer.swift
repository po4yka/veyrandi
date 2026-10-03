import Foundation

/// Marker for actual business records that may appear in heterogeneous input manifests.
public protocol DomainEntity: Sendable {}

/// Type erasure preserves a target witness; callers cannot supply a raw type-name/ID pair.
/// This in-memory value is not a wire or persistence format.
public struct EntityPointer: Hashable, Sendable {
    public let spaceID: SpaceID
    public let rawValue: UUID
    public let typeName: String
    private let typeIdentity: ObjectIdentifier

    public init<Entity: DomainEntity>(_ reference: ScopedReference<Entity>) {
        spaceID = reference.spaceID
        rawValue = reference.id.rawValue
        typeName = String(reflecting: Entity.self)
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
