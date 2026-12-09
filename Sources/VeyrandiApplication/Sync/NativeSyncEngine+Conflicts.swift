public import Foundation

extension NativeSyncEngine {
    public func dismiss(_ conflict: NativeSyncConflict) async throws {
        try await queue.run { try await self.dismissed(conflict) }
    }

    private func dismissed(_ conflict: NativeSyncConflict) async throws {
        guard var state = try await services.state.read(spaceID: spaceID) else { return }
        state.dismissed.insert(conflict.operationID)
        try await services.state.save(state, spaceID: spaceID)
    }

    public func versions(of conflict: NativeSyncConflict) async throws -> NativeSyncConflictVersions {
        guard let command = try await held(conflict) else { return .init(records: []) }
        return try await ledger().versions(of: command, spaceID: spaceID)
    }

    public func keepRejected(_ conflict: NativeSyncConflict, at instant: Date? = nil) async throws {
        let instant = instant ?? now()
        try await queue.run {
            guard let command = try await self.held(conflict),
                try await self.services.state.read(spaceID: self.spaceID)?.dismissed.contains(conflict.operationID)
                    != true
            else { return }
            try await self.ledger().reapply(command, spaceID: self.spaceID, at: instant)
            try await self.dismissed(conflict)
        }
    }

    private func held(_ conflict: NativeSyncConflict) async throws -> NativeSyncCommand? {
        try await services.state.read(spaceID: spaceID)?.held.first { $0.operationID == conflict.operationID }
    }
}
