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

    func fetch(spaceID: SpaceID, after token: Data?) async throws -> (envelopes: [NativeSyncEnvelope], token: Data?) {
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
}

struct UnusedKeyStore: NativeSyncKeyStore {
    func key(spaceID: SpaceID) async throws -> NativeSyncKey? { throw UnavailableSyncPart() }
    func kit(spaceID: SpaceID) async throws -> NativeSyncRecoveryKit? { throw UnavailableSyncPart() }
    func save(_ key: NativeSyncKey, kit: NativeSyncRecoveryKit) async throws { throw UnavailableSyncPart() }
    func epochKeys(spaceID: SpaceID) async throws -> [Int: NativeSyncKey] { throw UnavailableSyncPart() }

    func saveEpochKey(_ key: NativeSyncKey, epoch: Int, spaceID: SpaceID) async throws {
        throw UnavailableSyncPart()
    }

    func remove(spaceID: SpaceID) async throws { throw UnavailableSyncPart() }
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
