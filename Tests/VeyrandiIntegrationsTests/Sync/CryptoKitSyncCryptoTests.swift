import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiIntegrations

struct CryptoKitSyncCryptoTests {
    private let crypto = CryptoKitSyncCrypto()

    @Test func headerFieldsAreAuthenticated() throws {
        let key = try crypto.newKey()
        let header = NativeSyncHeader(spaceID: SpaceID(), objectID: UUID())
        let envelope = try crypto.seal(Data("synthetic".utf8), header: header, key: key)
        #expect(try crypto.open(envelope, key: key) == Data("synthetic".utf8))
        for changed in [
            NativeSyncHeader(spaceID: SpaceID(), objectID: header.objectID),
            NativeSyncHeader(spaceID: header.spaceID, objectID: UUID()),
            NativeSyncHeader(spaceID: header.spaceID, objectID: header.objectID, epoch: 2),
        ] {
            let moved = try NativeSyncEnvelope(header: changed, sealed: envelope.sealed)
            #expect(throws: NativeSyncError.damaged) { try crypto.open(moved, key: key) }
        }
        #expect(throws: NativeSyncError.damaged) { try crypto.open(envelope, key: crypto.newKey()) }
    }

    @Test func keyRecordOpensOnlyWithItsKitBookAndEpoch() throws {
        let space = SpaceID()
        let key = try crypto.newKey()
        let kit = try crypto.newRecoveryKit(spaceID: space)
        let record = try crypto.seal(key, epoch: 2, with: kit)
        #expect(try crypto.open(record, epoch: 2, with: kit) == key)
        #expect(record.sealed.range(of: key.bytes) == nil)
        #expect(throws: NativeSyncError.wrongRecoveryKit) {
            try crypto.open(record, epoch: 2, with: crypto.newRecoveryKit(spaceID: space))
        }
        #expect(throws: NativeSyncError.wrongRecoveryKit) {
            try crypto.open(record, epoch: 2, with: NativeSyncRecoveryKit(spaceID: SpaceID(), code: kit.code))
        }
        #expect(throws: NativeSyncError.wrongRecoveryKit) { try crypto.open(record, epoch: 3, with: kit) }
        #expect(String(describing: kit) == "<redacted recovery kit>")
        #expect(String(describing: key) == "<redacted sync key>")
    }
}
