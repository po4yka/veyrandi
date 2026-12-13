public import Foundation
import VeyrandiCore

extension NativeSyncEngine {
    public func versions(of conflict: NativeSyncConflict) async throws -> NativeSyncConflictVersions {
        guard let state = try await services.state.read(spaceID: spaceID),
            !state.dismissed.contains(conflict.operationID),
            let command = state.held.first(where: { $0.operationID == conflict.operationID })
        else { throw NativeSyncError.operationConflict }
        return try await exchange.ledger().versions(of: command, spaceID: spaceID)
    }

    public func dismiss(_ review: NativeSyncConflictVersions) async throws {
        try await resolve(review, keepRejected: false, at: now())
    }

    public func keepRejected(_ review: NativeSyncConflictVersions, at instant: Date? = nil) async throws {
        try await resolve(review, keepRejected: true, at: instant ?? now())
    }

    private func resolve(_ review: NativeSyncConflictVersions, keepRejected: Bool, at instant: Date) async throws {
        try await queue.run {
            guard review.basis.spaceID == self.spaceID,
                var state = try await self.services.state.read(spaceID: self.spaceID)
            else { throw NativeSyncError.operationConflict }
            let id = review.command.operationID
            guard state.held.contains(review.command) else { throw NativeSyncError.operationConflict }
            try await self.exchange.ledger().resolve(
                review, keepRejected: keepRejected, alreadyDismissed: state.dismissed.contains(id), at: instant)
            guard state.dismissed.insert(id).inserted else { return }
            try await self.services.state.save(state, spaceID: self.spaceID)
        }
    }
}
