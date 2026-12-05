import CryptoKit
import Foundation

extension NativeSyncEngine {
    private struct DeviceRecord: Codable {
        let publicKey: Data
        let syncID: Data
        let entered: Date?
        let author: UUID
        let name: String
        let lastSync: Date
        let account: String
        let participant: String?
    }

    func announceNow() async {
        do {
            guard let state = try await services.state.read(spaceID: spaceID) else { return }
            let ring = try await keyRing()
            let announced = try await announce(state, ring: ring, at: Date())
            try await saveWhileEnabled(announced)
        } catch {
            NativeFailureLog.record("Device announcement", error)
        }
    }

    func announce(_ current: NativeSyncState, ring: [Int: NativeSyncKey], at instant: Date) async throws
        -> NativeSyncState
    {
        var state = current
        let (key, epoch) = try newest(ring)
        let own = try await ownDevice(
            deviceID: state.deviceID, at: instant,
            entered: try await services.keys.vault(spaceID: spaceID)?.lastCopy?.entered)
        let envelope = try deviceEnvelope(own.device, entered: own.device.entered, key: key, epoch: epoch)
        let written = try await services.transport.upload([envelope], salt: state.salt, spaceID: spaceID).written
        if written.contains(own.device.id) {
            let listed = state.devices.first { $0.id == own.device.id }
            var device = own.device
            device.owner = own.identity
            device.firstRead = listed?.firstRead ?? instant
            state.devices = state.devices.filter { $0.id != device.id } + [device]
        }
        return state
    }

    func ownDevice(deviceID: UUID, at instant: Date, entered: Date?) async throws
        -> (device: NativeSyncDevice, identity: String)
    {
        guard let grant = try await services.keys.grantKey(spaceID: spaceID) else { throw NativeSyncError.missingKey }
        let identity = try await services.transport.accountIdentity() ?? ""
        let account = SHA256.hash(data: Data(identity.utf8)).map { String(format: "%02x", $0) }.joined()
        let device = NativeSyncDevice(
            publicKey: grant.publicKey, author: deviceID, name: services.device.name, lastSync: instant,
            entered: entered, account: account, participant: try await services.device.participant())
        return (device, identity)
    }

    func deviceEnvelope(
        _ device: NativeSyncDevice, entered: Date?, key: NativeSyncKey, epoch: Int
    ) throws -> NativeSyncEnvelope {
        let record = DeviceRecord(
            publicKey: device.publicKey, syncID: device.syncID.bytes, entered: entered, author: device.author,
            name: device.name, lastSync: device.lastSync, account: device.account, participant: device.participant)
        let header = NativeSyncHeader(
            spaceID: spaceID, objectID: device.id, epoch: epoch, format: NativeSyncHeader.deviceFormat)
        return try services.crypto.seal(try JSONEncoder().encode(record), header: header, key: key)
    }

    func applyDeviceRecords(
        _ envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, to current: NativeSyncState,
        ring: [Int: NativeSyncKey], identity: String?
    ) -> NativeSyncState {
        var state = current
        let instant = Date()
        for envelope in envelopes where envelope.header.format == NativeSyncHeader.deviceFormat {
            let id = envelope.header.objectID
            guard let record = open(DeviceRecord.self, envelope, ring: ring),
                case let syncID = NativeSyncID(publicKey: record.publicKey),
                syncID.bytes == record.syncID, syncID.recordID == id
            else {
                state.unreadable.insert(id)
                continue
            }
            state.unreadable.remove(id)
            let previous = state.devices.first { $0.id == id }
            if let creator = envelope.creator, let writer = envelope.writer, creator != writer {
                if let index = state.devices.firstIndex(where: { $0.id == id }) { state.devices[index].listed = false }
                continue
            }
            let listed = identity != nil && envelope.creator == identity && envelope.writer == identity
            state.devices =
                state.devices.filter { $0.id != id } + [
                    device(
                        record, owner: envelope.creator ?? previous?.owner,
                        listed: listed, firstRead: previous?.firstRead ?? instant)
                ]
        }
        for index in state.devices.indices where deleted.contains(state.devices[index].id) {
            state.devices[index].recordDeleted = true
        }
        return state
    }

    func rememberFirstReads(_ current: NativeSyncState) async throws -> NativeSyncState {
        var state = current
        guard var vault = try await services.keys.vault(spaceID: spaceID) else { return state }
        let kept = Set(state.devices.filter { $0.listed || $0.recordDeleted }.map(\.syncID))
        let before = vault
        for index in state.devices.indices {
            let syncID = state.devices[index].syncID
            if !vault.noteFirstRead(of: syncID, at: state.devices[index].firstRead, keeping: kept) {
                NativeFailureLog.record("Device list", NativeSyncError.storageFull)
            }
            if let date = vault.firstRead(of: syncID) { state.devices[index].firstRead = date }
        }
        if vault != before { try await services.keys.write(vault) }
        return state
    }

    private func device(
        _ record: DeviceRecord, owner: String?, listed: Bool, firstRead: Date
    ) -> NativeSyncDevice {
        .init(
            publicKey: record.publicKey, author: record.author, name: record.name, lastSync: record.lastSync,
            entered: record.entered, account: record.account, participant: record.participant,
            owner: owner, listed: listed, firstRead: firstRead)
    }

    private func newest(_ ring: [Int: NativeSyncKey]) throws -> (NativeSyncKey, Int) {
        guard let epoch = ring.keys.max(), let key = ring[epoch] else { throw NativeSyncError.missingKey }
        return (key, epoch)
    }

    private func open<Value: Decodable>(
        _ type: Value.Type, _ envelope: NativeSyncEnvelope, ring: [Int: NativeSyncKey]
    ) -> Value? {
        guard envelope.header.spaceID == spaceID, let key = ring[envelope.header.epoch] else { return nil }
        do {
            let plaintext = try services.crypto.open(envelope, key: key)
            return try JSONDecoder().decode(type, from: plaintext)
        } catch {
            NativeFailureLog.record("Device record opening", error)
            return nil
        }
    }
}
