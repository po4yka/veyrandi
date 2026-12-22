import CommonCrypto
import CryptoKit
public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public struct CryptoKitSyncCrypto: NativeSyncCrypto {
    private static let keyRecordFormat = Data("veyrandi-sync-key-1".utf8)
    static let kitCodeRounds: UInt32 = 600_000
    private static let grantSuite = HPKE.Ciphersuite.Curve25519_SHA256_ChachaPoly
    private static let memberSuite = HPKE.Ciphersuite.XWingMLKEM768X25519_SHA256_AES_GCM_256

    private enum Label: String {
        case grant = "veyrandi-sync-grant-1"
        case zoneKey = "veyrandi-sync-zone-key-seal-1"
        case kitCode = "veyrandi-sync-kit-code-1"
        case copyCheck = "veyrandi-sync-copy-check-1"
        case kitMark = "veyrandi-sync-kit-mark-1"
        case parentKey = "veyrandi-sync-parent-key-1"
        case parentProof = "veyrandi-sync-parent-proof-1"
        case carried = "veyrandi-sync-carried-keys-1"
        case ownerPart = "veyrandi-share-owner-part-1"
        case terms = "veyrandi-share-terms-1"
        case invitationKey = "veyrandi-share-invitation-key-1"
        case memberProof = "veyrandi-share-member-proof-1"
        case memberKeys = "veyrandi-share-member-keys-1"
        case ownerSigner = "veyrandi-share-owner-signer-1"

        func info(_ spaceID: SpaceID) -> Data { Data((rawValue + "|" + spaceID.rawValue.uuidString).utf8) }
    }

    public init() {}

    public func newKey() throws -> NativeSyncKey {
        try NativeSyncKey(bytes: SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) })
    }

    public func newRecoveryKit(spaceID: SpaceID) throws -> NativeSyncRecoveryKit {
        try .init(spaceID: spaceID, code: SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) })
    }

    public func seal(_ key: NativeSyncKey, epoch: Int, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKeyRecord {
        try seal(key, epoch: epoch, salt: SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }, with: kit)
    }

    public func seal(
        _ key: NativeSyncKey, epoch: Int, salt: Data, with kit: NativeSyncRecoveryKit
    ) throws -> NativeSyncKeyRecord {
        guard salt.count == 32 else { throw NativeSyncError.damaged }
        let sealed = try AES.GCM.seal(
            key.bytes, using: wrapping(kit, salt: salt), authenticating: Self.authenticated(kit.spaceID, epoch: epoch))
        guard let combined = sealed.combined else { throw NativeSyncError.damaged }
        return .init(salt: salt, sealed: combined)
    }

    public func open(
        _ record: NativeSyncKeyRecord, epoch: Int, with kit: NativeSyncRecoveryKit
    ) throws -> NativeSyncKey {
        guard record.salt.count == 32, record.sealed.count == 12 + 32 + 16 else { throw NativeSyncError.damaged }
        do {
            let box = try AES.GCM.SealedBox(combined: record.sealed)
            let bytes = try AES.GCM.open(
                box, using: wrapping(kit, salt: record.salt),
                authenticating: Self.authenticated(kit.spaceID, epoch: epoch))
            return try NativeSyncKey(bytes: bytes)
        } catch { throw NativeSyncError.wrongRecoveryKit }
    }

    public func seal(_ plaintext: Data, header: NativeSyncHeader, key: NativeSyncKey) throws -> NativeSyncEnvelope {
        let sealed = try AES.GCM.seal(
            plaintext, using: SymmetricKey(data: key.bytes), authenticating: header.authenticatedData)
        guard let combined = sealed.combined else { throw NativeSyncError.damaged }
        return try .init(header: header, sealed: combined)
    }

    public func open(_ envelope: NativeSyncEnvelope, key: NativeSyncKey) throws -> Data {
        guard envelope.sealed.count >= 28 else { throw NativeSyncError.damaged }
        do {
            let box = try AES.GCM.SealedBox(combined: envelope.sealed)
            return try AES.GCM.open(
                box, using: SymmetricKey(data: key.bytes), authenticating: envelope.header.authenticatedData)
        } catch { throw NativeSyncError.damaged }
    }

    public func sealZone(
        _ key: NativeSyncKey, salt: Data, parents: [NativeSyncParentProof], carried: Data,
        with kit: NativeSyncRecoveryKit
    ) throws -> NativeSyncZoneKeyRecord {
        guard salt.count == 32, parents.count <= NativeSyncParentKey.limit else { throw NativeSyncError.damaged }
        let sealed = try AES.GCM.seal(
            key.bytes, using: zoneWrapping(kit, salt: salt), authenticating: Self.zoneData(salt, parents: parents))
        guard let combined = sealed.combined else { throw NativeSyncError.damaged }
        return .init(salt: salt, sealed: combined, parents: parents, carried: carried)
    }

    public func openZone(_ record: NativeSyncZoneKeyRecord, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKey {
        guard record.salt.count == 32, record.sealed.count == 12 + 32 + 16,
            record.parents.count <= NativeSyncParentKey.limit
        else { throw NativeSyncError.damaged }
        do {
            let bytes = try AES.GCM.open(
                AES.GCM.SealedBox(combined: record.sealed), using: zoneWrapping(kit, salt: record.salt),
                authenticating: Self.zoneData(record.salt, parents: record.parents))
            return try NativeSyncKey(bytes: bytes)
        } catch { throw NativeSyncError.wrongRecoveryKit }
    }

    public func newGrantKey() throws -> NativeSyncGrantKey {
        try .init(privateKey: Curve25519.KeyAgreement.PrivateKey().rawRepresentation)
    }

    public func sealGrant(_ kit: NativeSyncRecoveryKit, to recipient: Data, salt: Data) throws -> NativeSyncGrant {
        try sealGrant(kit, to: recipient, salt: salt, syncID: NativeSyncID(publicKey: recipient))
    }

    func sealGrant(
        _ kit: NativeSyncRecoveryKit, to recipient: Data, salt: Data, syncID: NativeSyncID
    ) throws -> NativeSyncGrant {
        guard salt.count == 32 else { throw NativeSyncError.damaged }
        let publicKey: Curve25519.KeyAgreement.PublicKey
        do { publicKey = try .init(rawRepresentation: recipient) } catch { throw NativeSyncError.damaged }
        let info = Self.grantInfo(kit.spaceID, salt: salt, recipient: syncID)
        var sender = try HPKE.Sender(recipientKey: publicKey, ciphersuite: Self.grantSuite, info: info)
        return .init(encapsulatedKey: sender.encapsulatedKey, sealed: try sender.seal(kit.code))
    }

    public func openGrant(
        _ grant: NativeSyncGrant, with key: NativeSyncGrantKey, salt: Data, spaceID: SpaceID
    ) throws -> NativeSyncRecoveryKit {
        guard salt.count == 32 else { throw NativeSyncError.wrongRecoveryKit }
        do {
            var recipient = try HPKE.Recipient(
                privateKey: Curve25519.KeyAgreement.PrivateKey(rawRepresentation: key.privateKey),
                ciphersuite: Self.grantSuite, info: Self.grantInfo(spaceID, salt: salt, recipient: key.syncID),
                encapsulatedKey: grant.encapsulatedKey)
            return try NativeSyncRecoveryKit(spaceID: spaceID, code: try recipient.open(grant.sealed))
        } catch { throw NativeSyncError.wrongRecoveryKit }
    }

    public func kitCode(of kit: NativeSyncRecoveryKit) throws -> NativeSyncKitCode {
        try .init(
            bits: Self.pbkdf2(
                kit.code, salt: Label.kitCode.info(kit.spaceID), rounds: Self.kitCodeRounds, count: 7))
    }

    static func pbkdf2(_ password: Data, salt: Data, rounds: UInt32, count: Int) throws -> Data {
        var derived = [UInt8](repeating: 0, count: count)
        let status = password.withUnsafeBytes { password in
            salt.withUnsafeBytes { salt in
                CCKeyDerivationPBKDF(
                    CCPBKDFAlgorithm(kCCPBKDF2), password.baseAddress?.assumingMemoryBound(to: CChar.self),
                    password.count, salt.baseAddress?.assumingMemoryBound(to: UInt8.self), salt.count,
                    CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), rounds, &derived, count)
            }
        }
        guard status == kCCSuccess else { throw NativeSyncError.damaged }
        return Data(derived)
    }

    public func copyCheck(of kit: NativeSyncRecoveryKit) throws -> NativeSyncCopyCheck {
        try .init(bits: derived(kit, .copyCheck, count: 5))
    }

    public func kitMark(of kit: NativeSyncRecoveryKit) -> Data { derived(kit, .kitMark, count: 32) }

    public func parentKey(of kit: NativeSyncRecoveryKit, salt: Data) throws -> NativeSyncParentKey {
        try .init(salt: salt, key: derived(kit, .parentKey, count: 32))
    }

    public func parentProof(
        _ parent: NativeSyncParentKey, copySalt: Data, kitMark: Data, spaceID: SpaceID
    ) throws -> NativeSyncParentProof {
        guard copySalt.count == 32, kitMark.count == 32 else { throw NativeSyncError.damaged }
        let code = HMAC<SHA256>.authenticationCode(
            for: Self.proofMessage(parent, copySalt: copySalt, kitMark: kitMark, spaceID: spaceID),
            using: SymmetricKey(data: parent.key))
        return try .init(salt: parent.salt, proof: Data(code))
    }

    public func isValid(
        _ proof: NativeSyncParentProof, parent: NativeSyncParentKey, copySalt: Data, kitMark: Data, spaceID: SpaceID
    ) -> Bool {
        guard proof.salt == parent.salt, copySalt.count == 32, kitMark.count == 32 else { return false }
        return HMAC<SHA256>.isValidAuthenticationCode(
            proof.proof,
            authenticating: Self.proofMessage(parent, copySalt: copySalt, kitMark: kitMark, spaceID: spaceID),
            using: SymmetricKey(data: parent.key))
    }

    public func sealCarried(_ keys: [NativeSyncParentKey], salt: Data, with kit: NativeSyncRecoveryKit) throws -> Data {
        guard salt.count == 32, keys.count <= NativeSyncParentKey.limit else { throw NativeSyncError.damaged }
        let sealed = try AES.GCM.seal(
            try JSONEncoder().encode(keys), using: SymmetricKey(data: derived(kit, .carried, count: 32)),
            authenticating: Self.carriedData(salt))
        guard let combined = sealed.combined else { throw NativeSyncError.damaged }
        return combined
    }

    public func openCarried(
        _ sealed: Data, salt: Data, with kit: NativeSyncRecoveryKit
    ) throws -> [NativeSyncParentKey] {
        let keys: [NativeSyncParentKey]
        do {
            let plain = try AES.GCM.open(
                AES.GCM.SealedBox(combined: sealed), using: SymmetricKey(data: derived(kit, .carried, count: 32)),
                authenticating: Self.carriedData(salt))
            keys = try JSONDecoder().decode([NativeSyncParentKey].self, from: plain)
        } catch { throw NativeSyncError.wrongRecoveryKit }
        guard keys.count <= NativeSyncParentKey.limit else { throw NativeSyncError.damaged }
        return keys
    }
}

extension CryptoKitSyncCrypto {
    public func ownerPartKey(of kit: NativeSyncRecoveryKit) throws -> NativeSyncKey {
        try .init(bytes: derived(kit, .ownerPart, count: 32))
    }

    public func termsKey(of secret: NativeSyncRecoveryKit) throws -> NativeSyncKey {
        try .init(bytes: derived(secret, .terms, count: 32))
    }

    public func memberProofKey(of secret: NativeSyncRecoveryKit) throws -> NativeSyncKey {
        try .init(bytes: derived(secret, .memberProof, count: 32))
    }

    public func invitationKey(of secret: NativeSyncRecoveryKit) throws -> NativeSyncMemberKey {
        try .init(seed: derived(secret, .invitationKey, count: 32))
    }

    public func newMemberKey() throws -> NativeSyncMemberKey {
        try .init(seed: XWingMLKEM768X25519.PrivateKey.generate().seedRepresentation)
    }

    public func shareOwnerKey(of kit: NativeSyncRecoveryKit) throws -> Data {
        try signer(of: kit).publicKey.rawRepresentation
    }

    public func sealKeys(
        _ keys: [Int: NativeSyncKey], to member: Data, invitationID: UUID, signedBy kit: NativeSyncRecoveryKit
    ) throws -> NativeSyncGrant {
        let recipient: XWingMLKEM768X25519.PublicKey
        do { recipient = try .init(rawRepresentation: member) } catch { throw NativeSyncError.damaged }
        let info = Self.memberInfo(kit.spaceID, invitationID: invitationID, member: member)
        let body = try JSONEncoder().encode(keys.mapValues(\.bytes))
        let signature = try signer(of: kit).signature(for: info + body)
        var sender = try HPKE.Sender(recipientKey: recipient, ciphersuite: Self.memberSuite, info: info)
        return .init(encapsulatedKey: sender.encapsulatedKey, sealed: try sender.seal(signature + body))
    }

    public func openKeys(
        _ grant: NativeSyncGrant, with member: NativeSyncMemberKey, invitationID: UUID, ownerKey: Data,
        spaceID: SpaceID
    ) throws -> [Int: NativeSyncKey] {
        let info = Self.memberInfo(spaceID, invitationID: invitationID, member: member.publicKey)
        do {
            var recipient = try HPKE.Recipient(
                privateKey: XWingMLKEM768X25519.PrivateKey(seedRepresentation: member.seed, publicKey: nil),
                ciphersuite: Self.memberSuite, info: info, encapsulatedKey: grant.encapsulatedKey)
            let plain = try recipient.open(grant.sealed)
            let body = Data(plain.dropFirst(Self.signatureLength))
            let owner = try Curve25519.Signing.PublicKey(rawRepresentation: ownerKey)
            guard owner.isValidSignature(plain.prefix(Self.signatureLength), for: info + body) else {
                throw NativeSyncError.damaged
            }
            return try JSONDecoder().decode([Int: Data].self, from: body).mapValues(NativeSyncKey.init(bytes:))
        } catch { throw NativeSyncError.wrongRecoveryKit }
    }

    private static let signatureLength = 64

    private func signer(of kit: NativeSyncRecoveryKit) throws -> Curve25519.Signing.PrivateKey {
        try .init(rawRepresentation: derived(kit, .ownerSigner, count: 32))
    }

    private static func memberInfo(_ spaceID: SpaceID, invitationID: UUID, member: Data) -> Data {
        Label.memberKeys.info(spaceID) + Data("|\(invitationID.uuidString)|".utf8) + Data(SHA256.hash(data: member))
    }

    private func derived(_ kit: NativeSyncRecoveryKit, _ label: Label, count: Int) -> Data {
        HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: kit.code), info: label.info(kit.spaceID), outputByteCount: count
        ).withUnsafeBytes { Data($0) }
    }

    private func wrapping(_ kit: NativeSyncRecoveryKit, salt: Data) -> SymmetricKey {
        HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: kit.code), salt: salt,
            info: Self.keyRecordFormat + Data(kit.spaceID.rawValue.uuidString.utf8), outputByteCount: 32)
    }

    private func zoneWrapping(_ kit: NativeSyncRecoveryKit, salt: Data) -> SymmetricKey {
        HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: kit.code), salt: salt, info: Label.zoneKey.info(kit.spaceID),
            outputByteCount: 32)
    }

    private static func zoneData(_ salt: Data, parents: [NativeSyncParentProof]) -> Data {
        parents.reduce(Data((NativeSyncKeyRecord.zoneFormat + "|").utf8) + salt + [UInt8(parents.count)]) {
            $0 + $1.salt + $1.proof
        }
    }

    private static func authenticated(_ spaceID: SpaceID, epoch: Int) -> Data {
        keyRecordFormat + Data("|\(spaceID.rawValue.uuidString)|\(epoch)".utf8)
    }

    private static func grantInfo(_ spaceID: SpaceID, salt: Data, recipient: NativeSyncID) -> Data {
        Label.grant.info(spaceID) + salt + recipient.bytes
    }

    private static func proofMessage(
        _ parent: NativeSyncParentKey, copySalt: Data, kitMark: Data, spaceID: SpaceID
    ) -> Data {
        Label.parentProof.info(spaceID) + copySalt + parent.salt + kitMark
    }

    private static func carriedData(_ salt: Data) -> Data {
        Data((NativeSyncKeyRecord.zoneFormat + "|" + Label.carried.rawValue + "|").utf8) + salt
    }
}
