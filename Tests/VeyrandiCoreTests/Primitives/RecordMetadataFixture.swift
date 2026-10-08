import Foundation
import VeyrandiCore

extension RecordMetadata {
    /// Test metadata for a record in `state`. A trashed record is updated at its removal, as the lifecycle requires.
    static func fixture(
        spaceID: SpaceID, revision: Revision = .initial, createdAt: Date = Date(), state: LifecycleState = .active
    ) throws -> RecordMetadata {
        var updatedAt = createdAt
        if case .trashed(let removal) = state { updatedAt = max(createdAt, removal) }
        return try RecordMetadata(
            spaceID: spaceID, revision: revision, createdAt: createdAt, updatedAt: updatedAt, state: state)
    }
}
