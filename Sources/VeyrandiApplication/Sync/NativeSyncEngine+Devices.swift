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

    private struct RemovalRecord: Codable {
        let device: UUID
        let removed: Bool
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
        guard let grant = try await services.keys.grantKey(spaceID: spaceID) else { throw NativeSyncError.missingKey }
        let identity = try await services.transport.accountIdentity() ?? ""
        let account = SHA256.hash(data: Data(identity.utf8)).map { String(format: "%02x", $0) }.joined()
        let record = DeviceRecord(
            publicKey: grant.publicKey, syncID: grant.syncID.bytes,
            entered: try await services.keys.vault(spaceID: spaceID)?.lastCopy?.entered, author: state.deviceID,
            name: services.device.name, lastSync: instant, account: account,
            participant: try await services.device.participant())
        let header = NativeSyncHeader(
            spaceID: spaceID, objectID: grant.syncID.recordID, epoch: epoch, format: NativeSyncHeader.deviceFormat)
        let envelope = try services.crypto.seal(try JSONEncoder().encode(record), header: header, key: key)
        let acknowledged = try await services.transport.upload([envelope], spaceID: spaceID)
        if acknowledged.contains(header.objectID) {
            let listed = state.devices.first { $0.id == header.objectID }
            state.devices =
                state.devices.filter { $0.id != header.objectID } + [
                    device(
                        record, removed: listed?.removed ?? false, owner: identity, listed: true,
                        firstRead: listed?.firstRead ?? instant)
                ]
        }
        return state
    }

    func writeRemoval(of device: UUID, removed: Bool) async throws {
        let (key, epoch) = try newest(try await keyRing())
        let header = NativeSyncHeader(
            spaceID: spaceID, objectID: Self.removalID(of: device), epoch: epoch, format: NativeSyncHeader.removalFormat
        )
        let body = try JSONEncoder().encode(RemovalRecord(device: device, removed: removed))
        let acknowledged = try await services.transport.upload(
            [try services.crypto.seal(body, header: header, key: key)], spaceID: spaceID)
        guard acknowledged.contains(header.objectID) else { throw NativeSyncError.transport }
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
            guard
                !state.devices.contains(where: {
                    $0.id != id && $0.author == record.author && $0.owner != (envelope.creator ?? previous?.owner)
                })
            else {
                state.unreadable.insert(id)
                continue
            }
            let listed = identity != nil && envelope.creator == identity && envelope.writer == identity
            state.devices =
                state.devices.filter { $0.id != id } + [
                    device(
                        record, removed: previous?.removed ?? false, owner: envelope.creator ?? previous?.owner,
                        listed: listed, firstRead: previous?.firstRead ?? instant)
                ]
        }
        for index in state.devices.indices where deleted.contains(state.devices[index].id) {
            state.devices[index].recordDeleted = true
        }
        return applyRemovals(envelopes, to: state, ring: ring)
    }

    private func applyRemovals(
        _ envelopes: [NativeSyncEnvelope], to current: NativeSyncState, ring: [Int: NativeSyncKey]
    ) -> NativeSyncState {
        var state = current
        for envelope in envelopes where envelope.header.format == NativeSyncHeader.removalFormat {
            guard let removal = open(RemovalRecord.self, envelope, ring: ring),
                Self.removalID(of: removal.device) == envelope.header.objectID
            else {
                state.unreadable.insert(envelope.header.objectID)
                continue
            }
            let targets = state.devices.indices.filter { state.devices[$0].author == removal.device }
            guard !targets.isEmpty else { continue }
            guard let writer = envelope.writer, targets.allSatisfy({ writer == state.devices[$0].owner }) else {
                state.unreadable.insert(envelope.header.objectID)
                continue
            }
            state.unreadable.remove(envelope.header.objectID)
            for index in targets { state.devices[index].removed = removal.removed }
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

    static func removalID(of device: UUID) -> UUID {
        var bytes = Array(SHA256.hash(data: Data("veyrandi-sync-removal|\(device.uuidString)".utf8)).prefix(16))
        bytes[6] = (bytes[6] & 0x0F) | 0x50
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        return bytes.withUnsafeBufferPointer { NSUUID(uuidBytes: $0.baseAddress) as UUID }
    }

    private func device(
        _ record: DeviceRecord, removed: Bool, owner: String?, listed: Bool, firstRead: Date
    ) -> NativeSyncDevice {
        .init(
            publicKey: record.publicKey, author: record.author, name: record.name, lastSync: record.lastSync,
            entered: record.entered, removed: removed, account: record.account, participant: record.participant,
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
