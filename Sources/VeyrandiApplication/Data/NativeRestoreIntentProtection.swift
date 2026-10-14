public import Foundation

public struct NativeRestoreIntentIdentity: Hashable, Sendable {
    public let operationID: UUID
    public let sourceArtifactID: UUID
    public init(operationID: UUID, sourceArtifactID: UUID) {
        self.operationID = operationID; self.sourceArtifactID = sourceArtifactID
    }
}

public protocol NativeRestoreIntentProtection: Sendable {
    func seal(_ plaintext: Data, identity: NativeRestoreIntentIdentity, recoveryCode: NativeBackupRecoveryCode) throws
        -> Data
    func open(_ ciphertext: Data, identity: NativeRestoreIntentIdentity, recoveryCode: NativeBackupRecoveryCode) throws
        -> Data
}
