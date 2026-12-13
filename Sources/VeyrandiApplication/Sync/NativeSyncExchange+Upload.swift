import Foundation

extension NativeSyncExchange {
    func upload(_ current: NativeSyncState, ring: [Int: NativeSyncKey]) async throws -> NativeSyncState {
        var state = current
        guard let epoch = ring.keys.max(), let key = ring[epoch] else { throw NativeSyncError.missingKey }
        let local = try await ledger().syncCommands(spaceID: spaceID, excluding: state.uploaded).map(\.command)
        let waiting = (local + state.held).filter { !state.uploaded.contains($0.operationID) }
            .sorted(by: NativeSyncCommand.precedes)
        var batch: [NativeSyncEnvelope] = []
        for command in waiting {
            let envelope = try seal(command, key: key, epoch: epoch)
            if isFull(batch, adding: envelope) {
                state = try await send(batch, in: state)
                batch = []
            }
            batch.append(envelope)
        }
        if !batch.isEmpty { state = try await send(batch, in: state) }
        return state
    }

    func isFull(_ batch: [NativeSyncEnvelope], adding next: NativeSyncEnvelope) -> Bool {
        guard !batch.isEmpty else { return false }
        let bytes = batch.reduce(next.sealed.count) { $0 + $1.sealed.count }
        return batch.count >= Self.batchSize || bytes > Self.batchBytes
    }

    func send(_ batch: [NativeSyncEnvelope], in current: NativeSyncState) async throws -> NativeSyncState {
        var state = current
        try await requireEnabled()
        let result = try await put(batch, salt: state.salt, ring: try await keyRing())
        state.uploaded.formUnion(result.written)
        state.unreadable.subtract(result.written)
        state.contested.subtract(result.written)
        state.contested.formUnion(result.contested)
        try await saveWhileEnabled(state)
        return state
    }

    func put(_ batch: [NativeSyncEnvelope], salt: Data?, ring: [Int: NativeSyncKey]) async throws
        -> (written: Set<UUID>, contested: Set<UUID>)
    {
        let result = try await services.transport.upload(batch, salt: salt, spaceID: spaceID)
        guard result.written.union(result.changed).isSuperset(of: batch.map(\.header.objectID)) else {
            throw NativeSyncError.transport
        }
        var written = result.written
        var contested: Set<UUID> = []
        for envelope in batch where result.changed.contains(envelope.header.objectID) {
            let id = envelope.header.objectID
            var replaced = false
            for _ in 1...NativeSyncServices.keySaveLimit where !replaced {
                let stored = try await services.transport.stored(id, salt: salt, spaceID: spaceID)
                if let current = stored?.envelope, current.header.objectID == id, open(current, ring: ring) != nil {
                    replaced = true
                } else {
                    replaced = try await services.transport.replace(
                        envelope, over: stored, salt: salt, spaceID: spaceID)
                }
            }
            if replaced { written.insert(id) } else { contested.insert(id) }
        }
        return (written, contested)
    }
}
