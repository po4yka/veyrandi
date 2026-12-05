import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct UnavailableSyncPart: Error {}

struct FailableStateStore: NativeSyncStateStore {
    let failing: Bool

    func copyTarget(spaceID: SpaceID) async throws -> NativeCloudCopyTarget? { throw UnavailableSyncPart() }
    func setCopyTarget(_ target: NativeCloudCopyTarget?, spaceID: SpaceID) async throws { throw UnavailableSyncPart() }

    func read(spaceID: SpaceID) async throws -> NativeSyncState? {
        if failing { throw UnavailableSyncPart() }
        return nil
    }

    func save(_ state: NativeSyncState, spaceID: SpaceID) async throws { throw UnavailableSyncPart() }
    func remove(spaceID: SpaceID, deletingBook: Bool) async throws { throw UnavailableSyncPart() }
}

struct UnusedTransport: NativeSyncTransport {
    func accountAvailable() async throws -> Bool { throw UnavailableSyncPart() }
    func accountIdentity() async throws -> String? { throw UnavailableSyncPart() }
    func keyRecord(spaceID: SpaceID) async throws -> NativeSyncKeyRecord? { throw UnavailableSyncPart() }
    func createKeyRecord(_ record: NativeSyncKeyRecord, spaceID: SpaceID) async throws { throw UnavailableSyncPart() }

    func upload(_ envelopes: [NativeSyncEnvelope], spaceID: SpaceID) async throws -> Set<UUID> {
        throw UnavailableSyncPart()
    }

    func fetch(spaceID: SpaceID, after token: Data?) async throws
        -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?)
    {
        throw UnavailableSyncPart()
    }

    func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) async throws { throw UnavailableSyncPart() }

    func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool) async throws
        -> Bool
    { throw UnavailableSyncPart() }
}

struct UnusedCrypto: NativeSyncCrypto {
    func newKey() throws -> NativeSyncKey { throw UnavailableSyncPart() }
    func newRecoveryKit(spaceID: SpaceID) throws -> NativeSyncRecoveryKit { throw UnavailableSyncPart() }

    func seal(_ key: NativeSyncKey, epoch: Int, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKeyRecord {
        throw UnavailableSyncPart()
    }

    func open(_ record: NativeSyncKeyRecord, epoch: Int, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKey {
        throw UnavailableSyncPart()
    }

    func seal(_ plaintext: Data, header: NativeSyncHeader, key: NativeSyncKey) throws -> NativeSyncEnvelope {
        throw UnavailableSyncPart()
    }

    func open(_ envelope: NativeSyncEnvelope, key: NativeSyncKey) throws -> Data { throw UnavailableSyncPart() }
    func newGrantKey() throws -> NativeSyncGrantKey { throw UnavailableSyncPart() }

    func sealGrant(_ kit: NativeSyncRecoveryKit, to recipient: Data, salt: Data) throws -> NativeSyncGrant {
        throw UnavailableSyncPart()
    }

    func openGrant(_ grant: NativeSyncGrant, with key: NativeSyncGrantKey, salt: Data, spaceID: SpaceID) throws
        -> NativeSyncRecoveryKit
    { throw UnavailableSyncPart() }

    func kitCode(of kit: NativeSyncRecoveryKit) throws -> NativeSyncKitCode { throw UnavailableSyncPart() }
    func copyCheck(of kit: NativeSyncRecoveryKit) throws -> NativeSyncCopyCheck { throw UnavailableSyncPart() }
    func kitMark(of kit: NativeSyncRecoveryKit) -> Data { Data() }

    func parentKey(of kit: NativeSyncRecoveryKit, salt: Data) throws -> NativeSyncParentKey {
        throw UnavailableSyncPart()
    }

    func parentProof(
        _ parent: NativeSyncParentKey, copySalt: Data, kitMark: Data, spaceID: SpaceID
    ) throws -> NativeSyncParentProof { throw UnavailableSyncPart() }

    func isValid(
        _ proof: NativeSyncParentProof, parent: NativeSyncParentKey, copySalt: Data, kitMark: Data, spaceID: SpaceID
    ) -> Bool { false }

    func sealCarried(_ keys: [NativeSyncParentKey], salt: Data, with kit: NativeSyncRecoveryKit) throws -> Data {
        throw UnavailableSyncPart()
    }

    func openCarried(_ sealed: Data, salt: Data, with kit: NativeSyncRecoveryKit) throws -> [NativeSyncParentKey] {
        throw UnavailableSyncPart()
    }

    func ownerPartKey(of kit: NativeSyncRecoveryKit) throws -> NativeSyncKey { throw UnavailableSyncPart() }
    func termsKey(of secret: NativeSyncRecoveryKit) throws -> NativeSyncKey { throw UnavailableSyncPart() }
}

struct UnusedKeyStore: NativeSyncKeyStore {
    func vault(spaceID: SpaceID) async throws -> NativeSyncVault? { throw UnavailableSyncPart() }
    func write(_ vault: NativeSyncVault) async throws { throw UnavailableSyncPart() }
    func removeVault(spaceID: SpaceID) async throws { throw UnavailableSyncPart() }
    func grantKey(spaceID: SpaceID) async throws -> NativeSyncGrantKey? { throw UnavailableSyncPart() }
    func saveGrantKey(_ key: NativeSyncGrantKey, spaceID: SpaceID) async throws { throw UnavailableSyncPart() }
    func removeGrantKey(spaceID: SpaceID) async throws { throw UnavailableSyncPart() }
}

struct NativeSyncAvailabilityTests {
    private func engine(failing: Bool) -> NativeSyncEngine {
        NativeSyncEngine(
            spaceID: SpaceID(),
            services: .init(
                ledger: nil, transport: UnusedTransport(), crypto: UnusedCrypto(), keys: UnusedKeyStore(),
                state: FailableStateStore(failing: failing)))
    }

    @Test func aBookWithNoSyncStateReadsAsOff() async {
        #expect(await engine(failing: false).statusIfReadable() == .off)
    }

    @Test func anUnreadableSyncStateGivesNoStatus() async {
        #expect(await engine(failing: true).statusIfReadable() == nil)
    }
}
