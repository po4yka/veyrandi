public import Foundation

public protocol NativeBackupFileReading: Sendable {
    func read(atURL url: URL) throws -> Data
}

public struct NativeOpenedDataRestore: Hashable, Sendable {
    public let artifactID: UUID
    public let ciphertext: Data
    public let archive: NativeDataArchive
    public init(artifactID: UUID, ciphertext: Data, archive: NativeDataArchive) {
        self.artifactID = artifactID; self.ciphertext = ciphertext; self.archive = archive
    }
}

extension NativeOpenedDataRestore: CustomDebugStringConvertible, CustomReflectable {
    public var debugDescription: String { "<authenticated restore input>" }
    public var customMirror: Mirror { Mirror(self, children: ["input": "<redacted>"]) }
}

public struct NativeDataRestorePreparation: Sendable {
    private let files: any NativeBackupFileReading
    private let encoder: any NativeDataArchiveEncoding
    private let protection: any NativeBackupProtection
    public init(
        files: any NativeBackupFileReading, encoder: any NativeDataArchiveEncoding,
        protection: any NativeBackupProtection
    ) {
        self.files = files; self.encoder = encoder; self.protection = protection
    }
    public func open(atURL url: URL, recoveryCode: NativeBackupRecoveryCode) throws -> NativeOpenedDataRestore {
        try Task.checkCancellation()
        let encrypted = try files.read(atURL: url)
        try Task.checkCancellation()
        let authenticated = try protection.open(encrypted, recoveryCode: recoveryCode)
        try Task.checkCancellation()
        let archive = try encoder.decode(authenticated.plaintext)
        try archive.requireAttachmentContent()
        try Task.checkCancellation()
        return .init(artifactID: authenticated.artifactID, ciphertext: encrypted, archive: archive)
    }
}
