public import Foundation

public enum NativeBackupProtectionError: Error, Equatable, Sendable {
    case invalidRecoveryCode
    case invalidEnvelope
    case unsupportedFormat
    case failedAuthentication
    case tooLarge
    case incompleteAttachments
}

/// The user keeps this secret separately from the encrypted artifact. It is never a Codable archive field.
public struct NativeBackupRecoveryCode: Hashable, Sendable {
    private let bytes: Data

    public init(keyMaterial: Data) throws {
        guard keyMaterial.count == 32 else { throw NativeBackupProtectionError.invalidRecoveryCode }
        bytes = keyMaterial
    }

    public init(displayText: String) throws {
        let text = displayText.filter { !$0.isWhitespace }
        guard let bytes = Data(base64Encoded: text), bytes.count == 32 else {
            throw NativeBackupProtectionError.invalidRecoveryCode
        }
        self.bytes = bytes
    }

    /// Read only for explicit user recovery review or copying the separate recovery code.
    public var displayText: String { bytes.base64EncodedString() }
    /// Read only by the backup cryptography adapter. Never include it in an artifact or diagnostics.
    public var keyMaterial: Data { bytes }
}

extension NativeBackupRecoveryCode: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "<redacted backup recovery code>" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["recoveryCode": "<redacted>"]) }
}

public struct NativeProtectedBackup: Hashable, Sendable {
    public let artifactID: UUID
    public let bytes: Data
    public let recoveryCode: NativeBackupRecoveryCode
    public init(artifactID: UUID, bytes: Data, recoveryCode: NativeBackupRecoveryCode) {
        self.artifactID = artifactID
        self.bytes = bytes
        self.recoveryCode = recoveryCode
    }
}

public struct NativeAuthenticatedBackup: Hashable, Sendable {
    public let artifactID: UUID
    public let plaintext: Data
    public init(artifactID: UUID, plaintext: Data) { self.artifactID = artifactID; self.plaintext = plaintext }
}

extension NativeAuthenticatedBackup: CustomDebugStringConvertible, CustomReflectable {
    public var debugDescription: String { "<authenticated local backup>" }
    public var customMirror: Mirror { Mirror(self, children: ["artifact": "<redacted>"]) }
}

/// Pure bounded cryptography. Source authority and local delivery are checked by the Data service.
public protocol NativeBackupProtection: Sendable {
    func seal(_ plaintext: Data) throws -> NativeProtectedBackup
    func open(_ artifact: Data, recoveryCode: NativeBackupRecoveryCode) throws -> NativeAuthenticatedBackup
}
