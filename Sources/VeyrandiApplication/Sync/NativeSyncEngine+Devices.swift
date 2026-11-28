import CryptoKit
import Foundation

extension NativeSyncEngine {
    private struct DeviceRecord: Codable {
        let id: UUID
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
        let identity = try await services.transport.accountIdentity() ?? ""
        let account = SHA256.hash(data: Data(identity.utf8)).map { String(format: "%02x", $0) }.joined()
        let record = DeviceRecord(
            id: state.deviceID, name: services.device.name, lastSync: instant, account: account,
            participant: try await services.device.participant())
        let header = NativeSyncHeader(
            spaceID: spaceID, objectID: record.id, epoch: epoch, format: NativeSyncHeader.deviceFormat)
        let envelope = try services.crypto.seal(try JSONEncoder().encode(record), header: header, key: key)
        let acknowledged = try await services.transport.upload([envelope], spaceID: spaceID)
        if acknowledged.contains(record.id) {
            let listed = state.devices.first { $0.id == record.id }
            state.devices =
                state.devices.filter { $0.id != record.id } + [
                    device(record, removed: listed?.removed ?? false, owner: listed?.owner)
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
        _ envelopes: [NativeSyncEnvelope], to current: NativeSyncState, ring: [Int: NativeSyncKey]
    ) -> NativeSyncState {
        var state = current
        for envelope in envelopes where envelope.header.format == NativeSyncHeader.deviceFormat {
            guard let record = open(DeviceRecord.self, envelope, ring: ring), record.id == envelope.header.objectID
            else {
                state.unreadable.insert(envelope.header.objectID)
                continue
            }
            state.unreadable.remove(envelope.header.objectID)
            if let creator = envelope.creator, let writer = envelope.writer, creator != writer { continue }
            let listed = state.devices.first { $0.id == record.id }
            state.devices =
                state.devices.filter { $0.id != record.id } + [
                    device(record, removed: listed?.removed ?? false, owner: envelope.creator ?? listed?.owner)
                ]
        }
        for envelope in envelopes where envelope.header.format == NativeSyncHeader.removalFormat {
            guard let removal = open(RemovalRecord.self, envelope, ring: ring),
                Self.removalID(of: removal.device) == envelope.header.objectID
            else {
                state.unreadable.insert(envelope.header.objectID)
                continue
            }
            guard let index = state.devices.firstIndex(where: { $0.id == removal.device }) else { continue }
            guard let writer = envelope.writer, writer == state.devices[index].owner else {
                state.unreadable.insert(envelope.header.objectID)
                continue
            }
            state.unreadable.remove(envelope.header.objectID)
            state.devices[index].removed = removal.removed
        }
        return state
    }

    static func removalID(of device: UUID) -> UUID {
        var bytes = Array(SHA256.hash(data: Data("veyrandi-sync-removal|\(device.uuidString)".utf8)).prefix(16))
        bytes[6] = (bytes[6] & 0x0F) | 0x50
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        return bytes.withUnsafeBufferPointer { NSUUID(uuidBytes: $0.baseAddress) as UUID }
    }

    private func device(_ record: DeviceRecord, removed: Bool, owner: String?) -> NativeSyncDevice {
        .init(
            id: record.id, name: record.name, lastSync: record.lastSync, removed: removed, account: record.account,
            participant: record.participant, owner: owner)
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
