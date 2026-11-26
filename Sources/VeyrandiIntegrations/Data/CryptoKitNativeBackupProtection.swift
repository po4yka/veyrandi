import CryptoKit
public import Foundation
public import VeyrandiApplication

public struct CryptoKitNativeBackupProtection: NativeBackupProtection {
    public static let maximumPlaintextBytes = NativeBackupLimits.archiveBytes
    public static let maximumEnvelopeBytes = NativeBackupLimits.artifactBytes
    public init() {}

    public func seal(_ plaintext: Data) throws -> NativeProtectedBackup {
        try seal(
            plaintext,
            recoveryCode: NativeBackupRecoveryCode(
                keyMaterial: SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }))
    }

    public func seal(
        _ plaintext: Data, recoveryCode recovery: NativeBackupRecoveryCode
    ) throws -> NativeProtectedBackup {
        guard plaintext.count <= Self.maximumPlaintextBytes else { throw NativeBackupProtectionError.tooLarge }
        let key = SymmetricKey(data: recovery.keyMaterial)
        let header = BackupAuthenticatedHeader(artifactID: UUID())
        let headerBytes = try Self.encode(header)
        let sealed = try AES.GCM.seal(plaintext, using: key, authenticating: headerBytes)
        guard let combined = sealed.combined else { throw NativeBackupProtectionError.invalidEnvelope }
        let envelope = try Self.encode(BackupEncryptedEnvelope(header: headerBytes, sealed: combined))
        guard envelope.count <= Self.maximumEnvelopeBytes else { throw NativeBackupProtectionError.tooLarge }
        return .init(artifactID: header.artifactID, bytes: envelope, recoveryCode: recovery)
    }

    public func open(_ artifact: Data, recoveryCode: NativeBackupRecoveryCode) throws -> NativeAuthenticatedBackup {
        let (envelope, header) = try Self.inspect(artifact)
        do {
            let box = try AES.GCM.SealedBox(combined: envelope.sealed)
            let plaintext = try AES.GCM.open(
                box, using: SymmetricKey(data: recoveryCode.keyMaterial), authenticating: envelope.header)
            guard plaintext.count <= Self.maximumPlaintextBytes else { throw NativeBackupProtectionError.tooLarge }
            return .init(artifactID: header.artifactID, plaintext: plaintext)
        } catch let error as NativeBackupProtectionError { throw error } catch {
            throw NativeBackupProtectionError.failedAuthentication
        }
    }

    static func requireBackupEnvelope(_ artifact: Data) throws {
        _ = try inspect(artifact)
    }

    private static func inspect(_ artifact: Data) throws -> (BackupEncryptedEnvelope, BackupAuthenticatedHeader) {
        guard artifact.count <= Self.maximumEnvelopeBytes else { throw NativeBackupProtectionError.tooLarge }
        let envelope: BackupEncryptedEnvelope
        let header: BackupAuthenticatedHeader
        do {
            envelope = try JSONDecoder().decode(BackupEncryptedEnvelope.self, from: artifact)
            header = try JSONDecoder().decode(BackupAuthenticatedHeader.self, from: envelope.header)
            guard try Self.encode(envelope) == artifact, try Self.encode(header) == envelope.header else {
                throw NativeBackupProtectionError.invalidEnvelope
            }
        } catch { throw NativeBackupProtectionError.invalidEnvelope }
        guard header.format == 1, header.purpose == BackupAuthenticatedHeader.backupPurpose else {
            throw NativeBackupProtectionError.unsupportedFormat
        }
        guard envelope.sealed.count >= 28 else { throw NativeBackupProtectionError.invalidEnvelope }
        return (envelope, header)
    }

    private static func encode<Value: Encodable>(_ value: Value) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(value)
    }
}

private struct BackupAuthenticatedHeader: Codable {
    static let backupPurpose = "veyrandi-native-local-backup"
    let format: Int
    let purpose: String
    let artifactID: UUID
    init(artifactID: UUID) {
        format = 1
        purpose = Self.backupPurpose
        self.artifactID = artifactID
    }
}

private struct BackupEncryptedEnvelope: Codable {
    let header: Data
    let sealed: Data
}
