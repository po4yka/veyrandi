public import Foundation
public import VeyrandiApplication

public struct NativeLocalDataDeliveryVerifier: NativeDataDeliveryVerifying {
    private let maximumBytes: Int
    public init(maximumBytes: Int = NativeBackupLimits.artifactBytes) { self.maximumBytes = maximumBytes }
    public func verify(bytes: Data, atURL url: URL) throws -> NativeDataDeliveryVerification {
        try Task.checkCancellation()
        guard maximumBytes >= 0, bytes.count <= maximumBytes else { return .oversized }
        guard url.isFileURL else { return .unavailable }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let handle = try FileHandle(forReadingFrom: url)
            defer {
                do { try handle.close() } catch { NativeFailureLog.record("delivery verifier close", error) }
            }
            let length = try handle.seekToEnd()
            guard length <= UInt64(maximumBytes) else { return .oversized }
            guard length == UInt64(bytes.count) else { return .mismatch }
            try handle.seek(toOffset: 0)
            return try compare(handle, expected: bytes)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            return .unavailable
        }
    }
    private func compare(_ handle: FileHandle, expected: Data) throws -> NativeDataDeliveryVerification {
        var offset = 0
        while offset < expected.count {
            try Task.checkCancellation()
            let count = min(64 * 1024, expected.count - offset)
            guard let chunk = try handle.read(upToCount: count), !chunk.isEmpty else { return .mismatch }
            let end = offset + chunk.count
            guard chunk == expected.subdata(in: offset..<end) else { return .mismatch }
            offset = end
        }
        try Task.checkCancellation()
        guard try handle.read(upToCount: 1)?.isEmpty != false else { return .mismatch }
        return .matches
    }
}
