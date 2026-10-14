import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeDeferredDeliveryWire: Codable {
    let artifactID: UUID
    let archive: Data
    let kind: String
    let bytes: Data
    let recoveryKey: Data?
    let registryStoreID: UUID
    let principalID: UUID
    let registryRevision: UInt64
    let revision: UInt64
    let state: String
    let attemptID: UUID?
    let unknownAttemptID: UUID?
    init(_ value: NativeDeferredDataDelivery) throws {
        artifactID = value.prepared.id; archive = try NativeDataArchiveCodec.encode(value.prepared.archive)
        switch value.prepared.payload {
        case .json(let data): kind = "json"; bytes = data; recoveryKey = nil
        case .recordCSV(let data): kind = "csv"; bytes = data; recoveryKey = nil
        case .protectedBackup(let backup):
            kind = "backup"; bytes = backup.bytes; recoveryKey = backup.recoveryCode.keyMaterial
        }
        registryStoreID = value.registry.storeID; principalID = value.registry.principal.rawValue
        registryRevision = value.registry.revision.rawValue; revision = value.revision.rawValue
        state = value.state.rawValue; attemptID = value.attemptID; unknownAttemptID = value.unknownAttemptID
    }
    func value() throws -> NativeDeferredDataDelivery {
        let decoded = try NativeDataArchiveCodec.decode(archive)
        let payload: NativeDataDeliveryPayload
        switch (kind, recoveryKey) {
        case ("json", nil):
            guard bytes == archive else { throw LedgerPersistenceError.invalidArchive }
            payload = .json(bytes)
        case ("csv", nil):
            guard try NativeRecordCSVEncoder().encode(decoded) == bytes else {
                throw LedgerPersistenceError.invalidArchive
            }
            payload = .recordCSV(bytes)
        case ("backup", .some(let key)):
            payload = .protectedBackup(
                .init(
                    artifactID: artifactID, bytes: bytes,
                    recoveryCode: try .init(keyMaterial: key)))
        default: throw LedgerPersistenceError.invalidArchive
        }
        guard let status = NativeDataDeliveryState(rawValue: state) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            prepared: .init(id: artifactID, archive: decoded, payload: payload),
            registry: .init(storeID: registryStoreID, principal: .init(principalID), revision: .init(registryRevision)),
            revision: .init(revision), state: status, attemptID: attemptID, unknownAttemptID: unknownAttemptID)
    }
}
