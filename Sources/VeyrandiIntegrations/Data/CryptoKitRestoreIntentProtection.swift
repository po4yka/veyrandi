import CryptoKit
public import Foundation
public import VeyrandiApplication

public struct CryptoKitRestoreIntentProtection: NativeRestoreIntentProtection {
    public static let maximumPlaintextBytes = 64 * 1024
    public static let maximumEnvelopeBytes = 96 * 1024
    public init() {}
    public func seal(
        _ plaintext: Data, identity: NativeRestoreIntentIdentity, recoveryCode: NativeBackupRecoveryCode
    ) throws -> Data {
        try Task.checkCancellation()
        guard plaintext.count <= Self.maximumPlaintextBytes else { throw NativeBackupProtectionError.tooLarge }
        let header = try Self.encode(RestoreIntentHeader(identity))
        let box = try AES.GCM.seal(plaintext, using: Self.key(recoveryCode, identity: identity), authenticating: header)
        guard let combined = box.combined else { throw NativeBackupProtectionError.invalidEnvelope }
        let envelope = try Self.encode(RestoreIntentEnvelope(header: header, sealed: combined))
        guard envelope.count <= Self.maximumEnvelopeBytes else { throw NativeBackupProtectionError.tooLarge }
        try Task.checkCancellation()
        return envelope
    }
    public func open(
        _ ciphertext: Data, identity: NativeRestoreIntentIdentity, recoveryCode: NativeBackupRecoveryCode
    ) throws -> Data {
        try Task.checkCancellation()
        guard ciphertext.count <= Self.maximumEnvelopeBytes else { throw NativeBackupProtectionError.tooLarge }
        let envelope = try JSONDecoder().decode(RestoreIntentEnvelope.self, from: ciphertext)
        let header = try JSONDecoder().decode(RestoreIntentHeader.self, from: envelope.header)
        guard try Self.encode(envelope) == ciphertext, try Self.encode(header) == envelope.header else {
            throw NativeBackupProtectionError.invalidEnvelope
        }
        guard header.format == 1, header.purpose == RestoreIntentHeader.purpose else {
            throw NativeBackupProtectionError.unsupportedFormat
        }
        guard header.operationID == identity.operationID, header.sourceArtifactID == identity.sourceArtifactID else {
            throw NativeBackupProtectionError.failedAuthentication
        }
        let plaintext: Data
        do {
            let box = try AES.GCM.SealedBox(combined: envelope.sealed)
            plaintext = try AES.GCM.open(
                box, using: Self.key(recoveryCode, identity: identity), authenticating: envelope.header)
        } catch { throw NativeBackupProtectionError.failedAuthentication }
        guard plaintext.count <= Self.maximumPlaintextBytes else { throw NativeBackupProtectionError.tooLarge }
        try Task.checkCancellation()
        return plaintext
    }
    private static func key(_ code: NativeBackupRecoveryCode, identity: NativeRestoreIntentIdentity) -> SymmetricKey {
        HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: code.keyMaterial),
            salt: Data(identity.sourceArtifactID.uuidString.utf8),
            info: Data((RestoreIntentHeader.purpose + "." + identity.operationID.uuidString).utf8), outputByteCount: 32)
    }
    private static func encode<Value: Encodable>(_ value: Value) throws -> Data {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(value)
    }
}
private struct RestoreIntentHeader: Codable {
    static let purpose = "veyrandi-native-pending-restore"
    let format: Int
    let purpose: String
    let operationID: UUID
    let sourceArtifactID: UUID
    init(_ identity: NativeRestoreIntentIdentity) {
        format = 1; purpose = Self.purpose
        operationID = identity.operationID; sourceArtifactID = identity.sourceArtifactID
    }
}
private struct RestoreIntentEnvelope: Codable {
    let header: Data
    let sealed: Data
}
