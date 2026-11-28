public import Foundation
public import VeyrandiApplication

public struct NativeLocalBackupFileReader: NativeBackupFileReading {
    public init() {}
    public func read(atURL url: URL) throws -> Data {
        try Task.checkCancellation()
        guard url.isFileURL else { throw CocoaError(.fileReadUnsupportedScheme) }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let handle = try FileHandle(forReadingFrom: url)
        defer {
            do { try handle.close() } catch { NativeFailureLog.record("backup reader close", error) }
        }
        let limit = CryptoKitNativeBackupProtection.maximumEnvelopeBytes
        let length = try handle.seekToEnd()
        guard length <= UInt64(limit) else { throw NativeBackupProtectionError.tooLarge }
        try handle.seek(toOffset: 0)
        var bytes = Data()
        bytes.reserveCapacity(Int(length))
        while true {
            try Task.checkCancellation()
            guard let chunk = try handle.read(upToCount: 64 * 1024), !chunk.isEmpty else { break }
            guard chunk.count <= limit - bytes.count else { throw NativeBackupProtectionError.tooLarge }
            bytes.append(chunk)
        }
        try Task.checkCancellation()
        return bytes
    }
}
