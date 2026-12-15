import Foundation

extension NativeSyncRemovalCoordinator {
    func continuedRemoval(_ start: NativeSyncPendingRemoval) async throws -> NativeSyncRemovalResult {
        var pending = start
        guard let made = pending.made else { throw NativeSyncError.removalNotDone }
        guard try await enrollment.ownerAccount() == made.ownerAccount else { throw NativeSyncError.accountUnavailable }
        guard made.zone.salt == made.account.salt else { throw NativeSyncError.keyRecordChanged }
        let key = try NativeSyncKey(bytes: made.key)
        let kit = try NativeSyncRecoveryKit(spaceID: spaceID, code: made.kit)
        let entered = try await services.keys.vault(spaceID: spaceID)?.lastCopy?.salt == made.zone.salt
        pending = try await writtenRemovalCopy(pending, made: made, key: key, kit: kit)
        if !entered {
            try await markJoined(pending)
            try await enrollment.enter(made.zone, key: key, kit: kit, account: made.ownerAccount)
        }
        try await carryState(pending, made: made)
        try await services.transport.deleteZones(salts: [pending.oldSalt], spaceID: spaceID)
        let signalWritten = await signal(made.account)
        if pending.stopAfterRemoval { try await stopped() }
        try await services.keys.removePendingRemoval(spaceID: spaceID)
        return .init(
            kitCode: try services.crypto.kitCode(of: kit), signalWritten: signalWritten,
            unconfirmed: try await services.state.read(spaceID: spaceID)?.unconfirmedDevices ?? [])
    }

    private func writtenRemovalCopy(
        _ start: NativeSyncPendingRemoval, made: NativeSyncPendingRemoval.Made, key: NativeSyncKey,
        kit: NativeSyncRecoveryKit
    ) async throws -> NativeSyncPendingRemoval {
        var pending = start
        let salt = made.zone.salt
        switch try await services.transport.zoneKeyRecord(salt: salt, spaceID: spaceID) {
        case .record(let written):
            guard written == made.zone else { throw NativeSyncError.keyRecordChanged }
            return pending
        case .noRecord where pending.stepSixStarted:
            break
        case let read:
            if read == .noZone {
                pending.uploaded = []
                try await services.keys.savePendingRemoval(pending, spaceID: spaceID)
                try await services.transport.makeZone(salt: salt, spaceID: spaceID)
            }
            pending = try await fill(pending, made: made, key: key, kit: kit)
            pending.stepSixStarted = true
            try await services.keys.savePendingRemoval(pending, spaceID: spaceID)
        }
        try await services.transport.writeZoneKeyRecord(made.zone, spaceID: spaceID)
        return pending
    }

    private func fill(
        _ start: NativeSyncPendingRemoval, made: NativeSyncPendingRemoval.Made, key: NativeSyncKey,
        kit: NativeSyncRecoveryKit
    ) async throws -> NativeSyncPendingRemoval {
        var pending = start
        let salt = made.zone.salt
        let ring = [1: key]
        let held = try await services.state.read(spaceID: spaceID)?.held ?? []
        let local = try await exchange.ledger().syncCommands(spaceID: spaceID, excluding: pending.uploaded).map(
            \.command)
        let waiting = (local + held).filter { !pending.uploaded.contains($0.operationID) }
            .sorted(by: NativeSyncCommand.precedes)
        var batch: [NativeSyncEnvelope] = []
        for command in waiting {
            let envelope = try exchange.seal(command, key: key, epoch: 1)
            if exchange.isFull(batch, adding: envelope) {
                pending = try await writeRemovalBatch(batch, pending: pending, salt: salt, ring: ring)
                batch = []
            }
            batch.append(envelope)
        }
        if !batch.isEmpty {
            pending = try await writeRemovalBatch(batch, pending: pending, salt: salt, ring: ring)
        }
        guard let deviceID = try await services.state.read(spaceID: spaceID)?.deviceID ?? services.device.id else {
            throw NativeSyncError.notEnabled
        }
        let own = try await exchange.ownDevice(deviceID: deviceID, at: exchange.now(), entered: exchange.now())
        let records =
            try [exchange.deviceEnvelope(own.device, entered: own.device.entered, key: key, epoch: 1)]
            + made.remaining.map { try exchange.deviceEnvelope($0, entered: nil, key: key, epoch: 1) }
        let written = try await services.transport.upload(records, salt: salt, spaceID: spaceID).written
        guard written.isSuperset(of: records.map(\.header.objectID)) else { throw NativeSyncError.transport }
        for device in made.granted {
            try await services.transport.writeGrant(
                try services.crypto.sealGrant(kit, to: device.publicKey, salt: salt), for: device.syncID, salt: salt,
                spaceID: spaceID)
        }
        if let related = services.related {
            let source = try NativeRelatedCopy(
                salt: pending.oldSalt, keys: made.sourceKeys.mapValues(NativeSyncKey.init(bytes:)))
            try await related.copy(
                from: source, to: .init(salt: salt, keys: ring), uploaded: pending.uploaded,
                account: try await enrollment.ownerAccount())
        }
        return pending
    }

    private func writeRemovalBatch(
        _ batch: [NativeSyncEnvelope], pending start: NativeSyncPendingRemoval, salt: Data, ring: [Int: NativeSyncKey]
    ) async throws -> NativeSyncPendingRemoval {
        let result = try await exchange.put(batch, salt: salt, ring: ring)
        var pending = start
        pending.uploaded.formUnion(result.written)
        try await services.keys.savePendingRemoval(pending, spaceID: spaceID)
        guard result.written.isSuperset(of: batch.map(\.header.objectID)) else {
            throw result.contested.isEmpty ? NativeSyncError.transport : NativeSyncError.operationConflict
        }
        return pending
    }

    private func carryState(_ pending: NativeSyncPendingRemoval, made: NativeSyncPendingRemoval.Made) async throws {
        if let previous = try await services.state.read(spaceID: spaceID), previous.salt != made.zone.salt {
            var state = exchange.freshState(salt: made.zone.salt)
            state.deviceID = previous.deviceID
            state.held = previous.held
            state.conflicts = previous.conflicts
            state.dismissed = previous.dismissed
            state.received = previous.received
            state.uploaded = pending.uploaded
            state.awaiting = made.remaining
            try await services.state.save(state, spaceID: spaceID)
        }
        try await enrollment.remember(generation: made.account.generation, account: made.ownerAccount)
    }

    private func signal(_ record: NativeSyncKeyRecord) async -> Bool {
        for _ in 1...NativeSyncServices.keySaveLimit {
            do {
                let read = try await services.transport.accountKeyRecord(spaceID: spaceID)
                if read?.activeKey == record { return true }
                try await services.transport.saveAccountKeyRecord(record, phase: .active, over: read, spaceID: spaceID)
                return true
            } catch NativeSyncError.keyRecordChanged {
                continue
            } catch {
                NativeFailureLog.record("Removal signal", error)
                return false
            }
        }
        return false
    }
}
