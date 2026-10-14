public import Foundation
import VeyrandiCore

public protocol NativeDataArchiveEncoding: Sendable {
    func encode(_ archive: NativeDataArchive) throws -> Data
    func decode(_ bytes: Data) throws -> NativeDataArchive
}

public enum NativeDataDeliveryFormat: Hashable, Sendable { case json, protectedBackup }
public enum NativeDataDeliveryPayload: Hashable, Sendable {
    case json(Data)
    case protectedBackup(NativeProtectedBackup)
    public var bytes: Data {
        switch self {
        case .json(let bytes): bytes
        case .protectedBackup(let backup): backup.bytes
        }
    }
}

public struct NativePreparedDataDelivery: Hashable, Sendable {
    public let id: UUID
    public let archive: NativeDataArchive
    public let payload: NativeDataDeliveryPayload
    public var suggestedFilename: String {
        switch payload {
        case .json: "veyrandi-\(id.uuidString).json"
        case .protectedBackup: "veyrandi-\(id.uuidString).backup"
        }
    }
}

extension NativePreparedDataDelivery: CustomDebugStringConvertible, CustomReflectable {
    public var debugDescription: String { "<prepared local artifact>" }
    public var customMirror: Mirror { Mirror(self, children: ["artifact": "<redacted>"]) }
}

public struct NativeDataDeliveryPreparation: Sendable {
    let encoder: any NativeDataArchiveEncoding
    let protection: any NativeBackupProtection
    public init(encoder: any NativeDataArchiveEncoding, protection: any NativeBackupProtection) {
        self.encoder = encoder; self.protection = protection
    }
    public func prepare(
        _ archive: NativeDataArchive, format: NativeDataDeliveryFormat
    ) throws -> NativePreparedDataDelivery {
        try Task.checkCancellation()
        let bytes = try encoder.encode(archive)
        guard try encoder.decode(bytes) == archive else { throw DomainValidationError.conflict }
        try Task.checkCancellation()
        switch format {
        case .json:
            return .init(id: UUID(), archive: archive, payload: .json(bytes))
        case .protectedBackup:
            let protected = try protection.seal(bytes)
            let authenticated = try protection.open(protected.bytes, recoveryCode: protected.recoveryCode)
            guard authenticated.artifactID == protected.artifactID, authenticated.plaintext == bytes else {
                throw NativeBackupProtectionError.failedAuthentication
            }
            try Task.checkCancellation()
            return .init(id: protected.artifactID, archive: archive, payload: .protectedBackup(protected))
        }
    }
}
