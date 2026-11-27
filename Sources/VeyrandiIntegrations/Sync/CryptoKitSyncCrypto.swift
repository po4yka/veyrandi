import CryptoKit
public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public struct CryptoKitSyncCrypto: NativeSyncCrypto {
    private static let keyRecordFormat = Data("veyrandi-sync-key-1".utf8)
    public init() {}

    public func newKey() throws -> NativeSyncKey {
        try NativeSyncKey(bytes: SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) })
    }

    public func newRecoveryKit(spaceID: SpaceID) throws -> NativeSyncRecoveryKit {
        try .init(spaceID: spaceID, code: SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) })
    }

    public func seal(_ key: NativeSyncKey, epoch: Int, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKeyRecord {
        let salt = SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }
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

    private func wrapping(_ kit: NativeSyncRecoveryKit, salt: Data) -> SymmetricKey {
        HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: kit.code), salt: salt,
            info: Self.keyRecordFormat + Data(kit.spaceID.rawValue.uuidString.utf8), outputByteCount: 32)
    }

    private static func authenticated(_ spaceID: SpaceID, epoch: Int) -> Data {
        keyRecordFormat + Data("|\(spaceID.rawValue.uuidString)|\(epoch)".utf8)
    }
}
