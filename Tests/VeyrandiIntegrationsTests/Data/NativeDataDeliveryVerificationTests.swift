import Foundation
import Testing
import VeyrandiApplication
import VeyrandiIntegrations

struct NativeDataDeliveryVerificationTests {
    @Test("Actual delivered bytes are compared across bounded stream chunks")
    func realFileMatchesOnlyTheOriginalArtifact() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appending(path: "synthetic.backup")
        let original = Data((0..<150_000).map { UInt8($0 % 251) })
        try original.write(to: url)
        let verifier = NativeLocalDataDeliveryVerifier()
        #expect(try verifier.verify(bytes: original, atURL: url) == .matches)
        var different = original
        different[65_537] ^= 1
        try different.write(to: url)
        #expect(try verifier.verify(bytes: original, atURL: url) == .mismatch)
        try original.dropLast().write(to: url)
        #expect(try verifier.verify(bytes: original, atURL: url) == .mismatch)
    }
    @Test("Unavailable and oversized files never imply matching delivery")
    func unreadableAndBoundedFilesRemainUnverified() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appending(path: "synthetic.backup")
        let verifier = NativeLocalDataDeliveryVerifier(maximumBytes: 8)
        #expect(try verifier.verify(bytes: Data([1]), atURL: url) == .unavailable)
        #expect(try verifier.verify(bytes: Data([1]), atURL: root) == .unavailable)
        try Data(repeating: 1, count: 9).write(to: url)
        #expect(try verifier.verify(bytes: Data([1]), atURL: url) == .oversized)
        #expect(try verifier.verify(bytes: Data(repeating: 1, count: 9), atURL: url) == .oversized)
    }
    @Test("A cancelled actual read returns no verification receipt")
    func cancellationCannotAcknowledgeOriginalBytes() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let original = Data("Synthetic cancellation bytes".utf8)
        try original.write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let task = Task { @concurrent in
            withUnsafeCurrentTask { $0?.cancel() }
            return try NativeLocalDataDeliveryVerifier().verify(bytes: original, atURL: url)
        }
        await #expect(throws: CancellationError.self) { _ = try await task.value }
        #expect(try Data(contentsOf: url) == original)
    }

}
