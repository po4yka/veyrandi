public import Foundation

/// Marker for actual business records that may appear in heterogeneous input manifests.
public protocol DomainEntity: Sendable {
    /// A fixed name of the record type. Orders and text that compare entity types use it, because the name that
    /// the runtime derives from the module and the type changes when a type moves or is renamed.
    static var stableTag: String { get }
}

/// Type erasure preserves a target witness; callers cannot supply a raw type-name/ID pair.
/// This in-memory value is not a wire or persistence format.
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
