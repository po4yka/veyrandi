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
    func resolve(
        _ review: NativeSyncConflictVersions, keepRejected: Bool, alreadyDismissed: Bool, at instant: Date
    ) async throws
}

public protocol NativeSyncCrypto: Sendable {
    func newKey() throws -> NativeSyncKey
    func newRecoveryKit(spaceID: SpaceID) throws -> NativeSyncRecoveryKit
    func seal(_ key: NativeSyncKey, epoch: Int, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKeyRecord
    func seal(_ key: NativeSyncKey, epoch: Int, salt: Data, with kit: NativeSyncRecoveryKit) throws
        -> NativeSyncKeyRecord
    func open(_ record: NativeSyncKeyRecord, epoch: Int, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKey
    func seal(_ plaintext: Data, header: NativeSyncHeader, key: NativeSyncKey) throws -> NativeSyncEnvelope
    func open(_ envelope: NativeSyncEnvelope, key: NativeSyncKey) throws -> Data
    func sealZone(
        _ key: NativeSyncKey, salt: Data, parents: [NativeSyncParentProof], carried: Data,
        with kit: NativeSyncRecoveryKit
    ) throws -> NativeSyncZoneKeyRecord
    func openZone(_ record: NativeSyncZoneKeyRecord, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKey
    func newGrantKey() throws -> NativeSyncGrantKey
    func sealGrant(_ kit: NativeSyncRecoveryKit, to recipient: Data, salt: Data) throws -> NativeSyncGrant
    func openGrant(_ grant: NativeSyncGrant, with key: NativeSyncGrantKey, salt: Data, spaceID: SpaceID) throws
        -> NativeSyncRecoveryKit
    func kitCode(of kit: NativeSyncRecoveryKit) throws -> NativeSyncKitCode
    func copyCheck(of kit: NativeSyncRecoveryKit) throws -> NativeSyncCopyCheck
    func kitMark(of kit: NativeSyncRecoveryKit) -> Data
    func parentKey(of kit: NativeSyncRecoveryKit, salt: Data) throws -> NativeSyncParentKey
    func parentProof(
        _ parent: NativeSyncParentKey, copySalt: Data, kitMark: Data, spaceID: SpaceID
    ) throws -> NativeSyncParentProof
    func isValid(
        _ proof: NativeSyncParentProof, parent: NativeSyncParentKey, copySalt: Data, kitMark: Data, spaceID: SpaceID
    ) -> Bool
    func sealCarried(_ keys: [NativeSyncParentKey], salt: Data, with kit: NativeSyncRecoveryKit) throws -> Data
    func openCarried(_ sealed: Data, salt: Data, with kit: NativeSyncRecoveryKit) throws -> [NativeSyncParentKey]
    func ownerPartKey(of kit: NativeSyncRecoveryKit) throws -> NativeSyncKey
    func termsKey(of secret: NativeSyncRecoveryKit) throws -> NativeSyncKey
    func memberProofKey(of secret: NativeSyncRecoveryKit) throws -> NativeSyncKey
    func invitationKey(of secret: NativeSyncRecoveryKit) throws -> NativeSyncMemberKey
    func newMemberKey() throws -> NativeSyncMemberKey
    func shareOwnerKey(of kit: NativeSyncRecoveryKit) throws -> Data
    func sealKeys(
        _ keys: [Int: NativeSyncKey], to member: Data, invitationID: UUID, signedBy kit: NativeSyncRecoveryKit
    ) throws -> NativeSyncGrant
    func openKeys(
        _ grant: NativeSyncGrant, with member: NativeSyncMemberKey, invitationID: UUID, ownerKey: Data,
        spaceID: SpaceID
    ) throws -> [Int: NativeSyncKey]
}

public protocol NativeSyncKeyStore: Sendable {
    func vault(spaceID: SpaceID) async throws -> NativeSyncVault?
    func write(_ vault: NativeSyncVault) async throws
    func removeVault(spaceID: SpaceID) async throws
    func grantKey(spaceID: SpaceID) async throws -> NativeSyncGrantKey?
    func saveGrantKey(_ key: NativeSyncGrantKey, spaceID: SpaceID) async throws
    func removeGrantKey(spaceID: SpaceID) async throws
    func pendingRemoval(spaceID: SpaceID) async throws -> NativeSyncPendingRemoval?
    func savePendingRemoval(_ removal: NativeSyncPendingRemoval, spaceID: SpaceID) async throws
    func removePendingRemoval(spaceID: SpaceID) async throws
}

extension NativeSyncKeyStore {
    public func key(spaceID: SpaceID) async throws -> NativeSyncKey? { try await vault(spaceID: spaceID)?.key() }

    public func kit(spaceID: SpaceID) async throws -> NativeSyncRecoveryKit? {
        try await vault(spaceID: spaceID)?.kit()
    }

    public func epochKeys(spaceID: SpaceID) async throws -> [Int: NativeSyncKey] {
        try await vault(spaceID: spaceID)?.epochKeys() ?? [:]
    }

    public func saveEpochKey(_ key: NativeSyncKey, epoch: Int, spaceID: SpaceID) async throws {
        guard var vault = try await vault(spaceID: spaceID) else { throw NativeSyncError.missingKey }
        try vault.setEpochKey(key, epoch: epoch)
        try await write(vault)
    }

    public func remove(spaceID: SpaceID) async throws {
        if var vault = try await vault(spaceID: spaceID) {
            vault.turnSyncOff()
            try await write(vault)
        }
        try await removeGrantKey(spaceID: spaceID)
    }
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
    func accountKeyRecord(spaceID: SpaceID) async throws -> NativeSyncAccountRecord?
    func saveAccountKeyRecord(
        _ key: NativeSyncKeyRecord, phase: NativeSyncPhase, over read: NativeSyncAccountRecord?, spaceID: SpaceID
    ) async throws
    func zoneSalts(spaceID: SpaceID) async throws -> [Data]
    func makeZone(salt: Data, spaceID: SpaceID) async throws
    func zoneKeyRecord(salt: Data, spaceID: SpaceID) async throws -> NativeSyncZoneRead
    func writeZoneKeyRecord(_ record: NativeSyncZoneKeyRecord, spaceID: SpaceID) async throws
    func grant(for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) async throws -> NativeSyncGrant?
    func writeGrant(_ grant: NativeSyncGrant, for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) async throws
    func deleteZones(salts: [Data], spaceID: SpaceID) async throws
    func upload(_ envelopes: [NativeSyncEnvelope], salt: Data?, spaceID: SpaceID) async throws -> NativeSyncUpload
    func stored(_ objectID: UUID, salt: Data?, spaceID: SpaceID) async throws -> NativeSyncStored?
    func replace(_ envelope: NativeSyncEnvelope, over stored: NativeSyncStored?, salt: Data?, spaceID: SpaceID)
        async throws -> Bool
    func fetch(salt: Data?, spaceID: SpaceID, after token: Data?) async throws
        -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?)
    func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) async throws
    func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool) async throws
        -> Bool
}
