public import Foundation

/// The phantom target binds identity to one domain record type.
public struct EntityID<Entity>: Hashable, Sendable {
    public let rawValue: UUID

    public init(_ rawValue: UUID = UUID()) { self.rawValue = rawValue }
}

public typealias SpaceID = EntityID<Space>

public struct ScopedReference<Entity>: Hashable, Sendable {
    public let spaceID: SpaceID
    public let id: EntityID<Entity>

    public init(spaceID: SpaceID, id: EntityID<Entity>) {
        self.spaceID = spaceID
        self.id = id
    }

    public func require(spaceID expected: SpaceID) throws {
        guard spaceID == expected else { throw DomainValidationError.scopeMismatch }
    }
}

public struct Revision: Hashable, Comparable, Sendable {
    public let rawValue: UInt64

    public init(_ rawValue: UInt64 = 0) { self.rawValue = rawValue }
    public static let initial = Self()

    public func advanced() throws -> Self {
        let (next, overflow) = rawValue.addingReportingOverflow(1)
        guard !overflow else { throw DomainValidationError.outOfRange("revision") }
        return Self(next)
    }

    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}
