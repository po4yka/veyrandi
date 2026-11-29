public import Foundation
public import VeyrandiCore

public protocol NativeSyncLedger: Sendable {
    func syncCommands(spaceID: SpaceID, excluding uploaded: Set<UUID>) async throws -> [(
        command: NativeSyncCommand, events: Set<UUID>
    )]
    func merge(_ incoming: [NativeSyncCommand], held: [NativeSyncCommand], spaceID: SpaceID) async throws
        -> NativeSyncMerge
    func journalEvents(spaceID: SpaceID) async throws -> [(operationID: UUID, events: Set<UUID>)]
    func requireRebuildable(spaceID: SpaceID) async throws
    func versions(of command: NativeSyncCommand, spaceID: SpaceID) async throws -> NativeSyncConflictVersions
    func reapply(_ command: NativeSyncCommand, spaceID: SpaceID, at instant: Date) async throws
}

public protocol NativeSyncCrypto: Sendable {
    func newKey() throws -> NativeSyncKey
    func newRecoveryKit(spaceID: SpaceID) throws -> NativeSyncRecoveryKit
    func seal(_ key: NativeSyncKey, epoch: Int, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKeyRecord
    func open(_ record: NativeSyncKeyRecord, epoch: Int, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKey
    func seal(_ plaintext: Data, header: NativeSyncHeader, key: NativeSyncKey) throws -> NativeSyncEnvelope
    func open(_ envelope: NativeSyncEnvelope, key: NativeSyncKey) throws -> Data
}

public protocol NativeSyncKeyStore: Sendable {
    func key(spaceID: SpaceID) async throws -> NativeSyncKey?
    func kit(spaceID: SpaceID) async throws -> NativeSyncRecoveryKit?
    func save(_ key: NativeSyncKey, kit: NativeSyncRecoveryKit) async throws
    func epochKeys(spaceID: SpaceID) async throws -> [Int: NativeSyncKey]
    func saveEpochKey(_ key: NativeSyncKey, epoch: Int, spaceID: SpaceID) async throws
    func remove(spaceID: SpaceID) async throws
}

public protocol NativeSyncStateStore: Sendable {
    func copyTarget(spaceID: SpaceID) async throws -> NativeCloudCopyTarget?
    func setCopyTarget(_ target: NativeCloudCopyTarget?, spaceID: SpaceID) async throws
    func read(spaceID: SpaceID) async throws -> NativeSyncState?
    func save(_ state: NativeSyncState, spaceID: SpaceID) async throws
    func remove(spaceID: SpaceID, deletingBook: Bool) async throws
}

public protocol NativeSyncTransport: Sendable {
    func accountAvailable() async throws -> Bool
    func accountIdentity() async throws -> String?
    func keyRecord(spaceID: SpaceID) async throws -> NativeSyncKeyRecord?
    func createKeyRecord(_ record: NativeSyncKeyRecord, spaceID: SpaceID) async throws
    func upload(_ envelopes: [NativeSyncEnvelope], spaceID: SpaceID) async throws -> Set<UUID>
    func fetch(spaceID: SpaceID, after token: Data?) async throws -> (envelopes: [NativeSyncEnvelope], token: Data?)
    func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) async throws
    func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool) async throws
        -> Bool
}
