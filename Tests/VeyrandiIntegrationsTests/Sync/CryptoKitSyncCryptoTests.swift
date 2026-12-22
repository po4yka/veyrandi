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

    @Test func memberKeysOpenOnlyForTheirDeviceInvitationBookAndOwner() throws {
        let kit = try crypto.newRecoveryKit(spaceID: SpaceID())
        let owner = try crypto.shareOwnerKey(of: kit)
        let member = try crypto.newMemberKey()
        let invitation = UUID()
        let keys = [1: try crypto.newKey(), 4: try crypto.newKey()]
        let grant = try crypto.sealKeys(keys, to: member.publicKey, invitationID: invitation, signedBy: kit)
        func opened(
            _ grant: NativeSyncGrant, _ member: NativeSyncMemberKey, _ invitation: UUID, _ owner: Data, _ space: SpaceID
        ) throws -> [Int: NativeSyncKey] {
            try crypto.openKeys(grant, with: member, invitationID: invitation, ownerKey: owner, spaceID: space)
        }
        #expect(try opened(grant, NativeSyncMemberKey(seed: member.seed), invitation, owner, kit.spaceID) == keys)
        #expect(keys.values.allSatisfy { grant.sealed.range(of: $0.bytes) == nil })
        let otherKit = try crypto.newRecoveryKit(spaceID: kit.spaceID)
        let forged = try crypto.sealKeys(keys, to: member.publicKey, invitationID: invitation, signedBy: otherKit)
        let wrong: [() throws -> [Int: NativeSyncKey]] = [
            { try opened(grant, crypto.newMemberKey(), invitation, owner, kit.spaceID) },
            { try opened(grant, member, UUID(), owner, kit.spaceID) },
            { try opened(grant, member, invitation, owner, SpaceID()) },
            { try opened(grant, member, invitation, crypto.shareOwnerKey(of: otherKit), kit.spaceID) },
            { try opened(forged, member, invitation, owner, kit.spaceID) },
        ]
        for open in wrong { #expect(throws: NativeSyncError.wrongRecoveryKit) { try open() } }
        #expect(throws: NativeSyncError.damaged) {
            try crypto.sealKeys(keys, to: Data([1]), invitationID: invitation, signedBy: kit)
        }
        #expect(throws: NativeSyncError.damaged) { try NativeSyncMemberKey(seed: Data([1])) }
        #expect(String(reflecting: member) == "<redacted member key>")
        #expect(Mirror(reflecting: member).children.map { "\($0.value)" } == ["<redacted>"])
    }

    @Test func eachUseOfALinkSecretHasItsOwnKey() throws {
        let secret = try crypto.newRecoveryKit(spaceID: SpaceID())
        let keys = [
            try crypto.memberProofKey(of: secret), try crypto.termsKey(of: secret), try crypto.ownerPartKey(of: secret),
            try .init(bytes: crypto.invitationKey(of: secret).seed),
        ]
        #expect(Set(keys).count == keys.count)
        #expect(try crypto.memberProofKey(of: secret) == keys[0])
    }
}
