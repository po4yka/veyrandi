public import Foundation
public import VeyrandiApplication
import VeyrandiCore

public enum NativeDataArchiveCodec {
    public static func encode(_ archive: NativeDataArchive) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let wire = try NativeDataWireArchive(archive)
        try wire.validateExpandedSize()
        let bytes = try encoder.encode(wire)
        guard bytes.count <= NativeBackupLimits.archiveBytes else { throw NativeBackupProtectionError.tooLarge }
        return bytes
    }
    public static func decode(_ bytes: Data) throws -> NativeDataArchive {
        guard bytes.count <= NativeBackupLimits.archiveBytes else { throw NativeBackupProtectionError.tooLarge }
        do {
            let wire = try JSONDecoder().decode(NativeDataWireArchive.self, from: bytes)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            guard try NativeStoredJSON.matches(bytes, encoded: encoder.encode(wire)) else {
                throw LedgerPersistenceError.invalidArchive
            }
            return try wire.value()
        } catch let error as DomainValidationError { throw error } catch {
            throw LedgerPersistenceError.invalidArchive
        }
    }
}
