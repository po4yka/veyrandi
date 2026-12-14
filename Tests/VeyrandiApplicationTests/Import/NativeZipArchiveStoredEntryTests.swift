import Foundation
import Testing
@testable import VeyrandiApplication

struct NativeZipArchiveStoredEntryTests {
    private func le(_ value: Int, _ width: Int) -> [UInt8] {
        (0..<width).map { UInt8((value >> (8 * $0)) & 0xFF) }
    }

    private func archive(name: String, content: String, centralSignature: Int = 0x0201_4b50) -> Data {
        let nameBytes = Array(name.utf8), body = Array(content.utf8)
        var local: [UInt8] = le(0x0403_4b50, 4) + le(20, 2) + le(0, 2) + le(0, 2) + le(0, 4) + le(0, 4)
        local += le(body.count, 4) + le(body.count, 4) + le(nameBytes.count, 2) + le(0, 2) + nameBytes + body
        var central: [UInt8] = le(centralSignature, 4) + le(20, 2) + le(20, 2) + le(0, 2) + le(0, 2) + le(0, 4)
        central += le(0, 4) + le(body.count, 4) + le(body.count, 4) + le(nameBytes.count, 2) + le(0, 2) + le(0, 2)
        central += le(0, 2) + le(0, 2) + le(0, 4) + le(0, 4) + nameBytes
        let end: [UInt8] =
            le(0x0605_4b50, 4) + le(0, 2) + le(0, 2) + le(1, 2) + le(1, 2) + le(central.count, 4)
            + le(local.count, 4) + le(0, 2)
        return Data(local + central + end)
    }

    @Test func aStoredEntryReadsBackItsBytesThroughTheStream() throws {
        let zip = try NativeZipArchive(archive(name: "a.txt", content: "stored text"))
        #expect(zip.names == ["a.txt"])
        let stream = try #require(try zip.stream("a.txt"))
        stream.open()
        #expect(stream.hasBytesAvailable)
        var buffer = [UInt8](repeating: 0, count: 64)
        let count = stream.read(&buffer, maxLength: buffer.count)
        #expect(String(bytes: buffer.prefix(count), encoding: .utf8) == "stored text")
        #expect(stream.read(&buffer, maxLength: buffer.count) == 0)
        #expect(stream.streamStatus == .atEnd)
        #expect(stream.streamError == nil)
        stream.close()
        #expect(stream.streamStatus == .closed)
        #expect(try zip.stream("missing") == nil)
    }

    @Test func reachingTheDeclaredSizeWithoutTheFinalBlockIsAnError() {
        let packed = Data([0, 3, 0, 252, 255, 97, 98, 99])
        let stream = NativeZipEntryStream(packed: packed, size: 3, deflated: true)
        stream.open()
        defer { stream.close() }
        var buffer = [UInt8](repeating: 0, count: 3)
        #expect(stream.read(&buffer, maxLength: buffer.count) == -1)
        #expect(stream.streamError as? NativeBankFileError == .unreadable)
    }

    @Test func theStreamKeepsNoBufferPropertiesOrRunLoop() throws {
        let zip = try NativeZipArchive(archive(name: "a.txt", content: "abc"))
        let stream = try #require(try zip.stream("a.txt"))
        var pointer: UnsafeMutablePointer<UInt8>?
        var length = 0
        #expect(!stream.getBuffer(&pointer, length: &length))
        #expect(stream.property(forKey: .dataWrittenToMemoryStreamKey) == nil)
        #expect(!stream.setProperty("x", forKey: .fileCurrentOffsetKey))
        stream.schedule(in: .main, forMode: .default)
        stream.remove(from: .main, forMode: .default)
        #expect(stream.streamStatus == .notOpen)
        #expect(!stream.hasBytesAvailable)
    }

    @Test func aCentralDirectoryEntryWithoutItsSignatureIsUnreadable() {
        #expect(throws: NativeBankFileError.unreadable) {
            try NativeZipArchive(archive(name: "a.txt", content: "abc", centralSignature: 0x1234))
        }
    }
}
