import Foundation

extension NativeSyncExchange {
    func downloadWithSnapshot(
        _ state: NativeSyncState, ring: [Int: NativeSyncKey]
    ) async throws -> NativeSyncState {
        do {
            return try await download(state, ring: ring)
        } catch NativeSyncSnapshotError.incomplete where state.token != nil {
            var full = state
            full.token = nil
            return try await download(full, ring: ring)
        }
    }

    private func download(_ current: NativeSyncState, ring: [Int: NativeSyncKey]) async throws -> NativeSyncState {
        var state = current
        let arrived = state.keyWaits.filter { ring[$0.key] != nil }
        for epoch in arrived.keys { state.keyWaits[epoch] = nil }
        if arrived.values.contains(where: { $0 >= Self.keyWaitLimit }) { state.token = nil }
        let fetched = try await services.transport.fetch(salt: state.salt, spaceID: spaceID, after: state.token)
        var incoming: [NativeSyncCommand] = []
        var deviceRecords: [NativeSyncEnvelope] = []
        var missing: Set<Int> = []
        for envelope in fetched.envelopes {
            if ring[envelope.header.epoch] == nil, envelope.header.epoch > 1 {
                missing.insert(envelope.header.epoch)
                state.unreadable.insert(envelope.header.objectID)
                continue
            }
            if envelope.header.format == NativeSyncHeader.deviceFormat {
                deviceRecords.append(envelope)
                continue
            }
            guard let command = open(envelope, ring: ring) else {
                state.unreadable.insert(envelope.header.objectID)
                state.uploaded.remove(envelope.header.objectID)
                continue
            }
            state.unreadable.remove(envelope.header.objectID)
            incoming.append(command)
        }
        state.uploaded.subtract(fetched.deleted)
        state = applyDeviceRecords(
            deviceRecords, deleted: fetched.deleted, to: state, ring: ring,
            identity: try await services.transport.accountIdentity())
        state = try await rememberFirstReads(state)
        try await requireEnabled()
        let known = try await incoming.isEmpty ? [] : Set(ledger().journalEvents(spaceID: spaceID).map(\.operationID))
        let fresh = incoming.filter { !known.contains($0.operationID) }
        let merge = try await ledger().merge(incoming, held: state.held, spaceID: spaceID)
        state.uploaded.formUnion(incoming.map(\.operationID))
        state.received.formUnion(fresh.map(\.operationID))
        state = record(merge.held, in: state)
        let waiting = missing.filter { state.keyWaits[$0, default: 0] < Self.keyWaitLimit }
        for epoch in waiting { state.keyWaits[epoch, default: 0] += 1 }
        for epoch in missing.subtracting(waiting) { state.keyWaits[epoch] = Self.keyWaitLimit }
        if !missing.isEmpty { await refreshKeys() }
        if waiting.isEmpty { state.token = fetched.token }
        return state
    }

    private func refreshKeys() async {
        do {
            try await services.access?.refreshKeys(spaceID: spaceID)
        } catch {
            NativeFailureLog.record("Sync key refresh", error)
        }
    }

    private func record(_ rejected: [NativeSyncCommand], in current: NativeSyncState) -> NativeSyncState {
        var state = current
        state.held = rejected
        let previous = Dictionary(state.conflicts.map { ($0.operationID, $0) }, uniquingKeysWith: { first, _ in first })
        state.conflicts = state.held.map { command in
            previous[command.operationID]
                ?? .init(
                    operationID: command.operationID,
                    origin: state.received.contains(command.operationID) ? .otherDevice : .thisDevice,
                    committedAt: command.committedAt)
        }
        return state
    }

    func freshState(salt: Data?) -> NativeSyncState { .init(deviceID: services.device.id ?? UUID(), salt: salt) }

}
