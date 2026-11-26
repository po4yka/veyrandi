import Foundation
import VeyrandiCore

extension RecordMetadata {
    static func fixture(
        spaceID: SpaceID, revision: Revision = .initial, createdAt: Date = Date(), state: LifecycleState = .active
    ) throws -> RecordMetadata {
        var updatedAt = createdAt
        if case .trashed(let removal) = state { updatedAt = max(createdAt, removal) }
        return try RecordMetadata(
            spaceID: spaceID, revision: revision, createdAt: createdAt, updatedAt: updatedAt, state: state)
    }
}
