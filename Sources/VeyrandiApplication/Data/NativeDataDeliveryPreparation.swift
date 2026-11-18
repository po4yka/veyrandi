public import Foundation
import VeyrandiCore

public protocol NativeDataArchiveEncoding: Sendable {
    func encode(_ archive: NativeDataArchive) throws -> Data
    func decode(_ bytes: Data) throws -> NativeDataArchive
}

public enum NativeDataDeliveryFormat: Hashable, Sendable { case json, protectedBackup, recordCSV }
public enum NativeDataDeliveryPayload: Hashable, Sendable {
    case json(Data)
    case recordCSV(Data)
    case protectedBackup(NativeProtectedBackup)
    public var isRecordCSV: Bool {
        if case .recordCSV = self { return true }; return false
    }
    public var requiresReadableReview: Bool {
        switch self {
        case .json, .recordCSV: true
        case .protectedBackup: false
        }
    }
    public var bytes: Data {
        switch self {
        case .json(let bytes), .recordCSV(let bytes): bytes
        case .protectedBackup(let backup): backup.bytes
        }
    }
}

public struct NativePreparedDataDelivery: Hashable, Sendable {
    public let id: UUID
    public let archive: NativeDataArchive
    public let payload: NativeDataDeliveryPayload
    public init(id: UUID, archive: NativeDataArchive, payload: NativeDataDeliveryPayload) {
        self.id = id; self.archive = archive; self.payload = payload
    }
    public var suggestedFilename: String {
        switch payload {
        case .json: "veyrandi-\(id.uuidString).json"
        case .recordCSV: "veyrandi-\(id.uuidString).csv"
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
    let recordCSV: any NativeRecordCSVEncoding
    public init(
        encoder: any NativeDataArchiveEncoding, protection: any NativeBackupProtection,
        recordCSV: any NativeRecordCSVEncoding
    ) {
        self.encoder = encoder; self.protection = protection; self.recordCSV = recordCSV
    }
    public func prepare(
        _ archive: NativeDataArchive, format: NativeDataDeliveryFormat
    ) throws -> NativePreparedDataDelivery {
        try Task.checkCancellation()
        // Only the encrypted file holds attachment content. The retained preparation keeps the descriptors.
        let retained = try archive.withoutAttachmentContent()
        // A backup without the content of its attachments cannot be restored, so no such file is made.
        if format == .protectedBackup { try archive.requireAttachmentContent() }
        let encoded = format == .protectedBackup ? archive : retained
        let bytes = try encoder.encode(encoded)
        guard try encoder.decode(bytes) == encoded else { throw DomainValidationError.conflict }
        try Task.checkCancellation()
        switch format {
        case .recordCSV:
            let projection = try recordCSV.encode(retained)
            try Task.checkCancellation()
            return .init(id: UUID(), archive: retained, payload: .recordCSV(projection))
        case .json:
            return .init(id: UUID(), archive: retained, payload: .json(bytes))
        case .protectedBackup:
            let protected = try protection.seal(bytes)
            let authenticated = try protection.open(protected.bytes, recoveryCode: protected.recoveryCode)
            guard authenticated.artifactID == protected.artifactID, authenticated.plaintext == bytes else {
                throw NativeBackupProtectionError.failedAuthentication
            }
            try Task.checkCancellation()
            return .init(id: protected.artifactID, archive: retained, payload: .protectedBackup(protected))
        }
    }
}
