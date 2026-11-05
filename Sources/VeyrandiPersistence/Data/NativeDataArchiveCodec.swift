public import Foundation
public import VeyrandiApplication
import VeyrandiCore

/// Closed current-format native snapshot coding. Decoding grants no access and writes no store.
public enum NativeDataArchiveCodec {
    public static func encode(_ archive: NativeDataArchive) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let bytes = try encoder.encode(NativeDataWireArchive(archive))
        guard bytes.count <= NativeBackupLimits.archiveBytes else { throw NativeBackupProtectionError.tooLarge }
        return bytes
    }
    public static func decode(_ bytes: Data) throws -> NativeDataArchive {
        guard bytes.count <= NativeBackupLimits.archiveBytes else { throw NativeBackupProtectionError.tooLarge }
        do {
            let wire = try JSONDecoder().decode(NativeDataWireArchive.self, from: bytes)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            guard try encoder.encode(wire) == bytes else { throw LedgerPersistenceError.invalidArchive }
            return try wire.value()
        } catch let error as DomainValidationError { throw error } catch {
            throw LedgerPersistenceError.invalidArchive
        }
    }
}
