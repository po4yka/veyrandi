import Foundation
import Testing
import VeyrandiApplication
import VeyrandiPersistence

struct NativeSelectedFilesTests {
    private let files = NativeSelectedFiles()

    private func temporaryFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(
            path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        return folder
    }

    @Test func aSelectedFileCanFillTheLastPartialBlockButCannotExceedItsLimit() async throws {
        let folder = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appending(path: "input.csv")
        let bytes = Data(repeating: 42, count: 65_536) + Data([17, 11])
        try bytes.write(to: file)
        #expect(try await files.read(file, maximumBytes: bytes.count) == bytes)
        await #expect(throws: NativeSelectedFileError.tooLarge) {
            try await files.read(file, maximumBytes: bytes.count - 1)
        }
        await #expect(throws: NativeSelectedFileError.unsupported) {
            try await files.read(folder, maximumBytes: Int.max)
        }
        await #expect(throws: NativeSelectedFileError.unsupported) {
            try await files.bookmark(file)
        }
        try Data().write(to: file)
        #expect(try await files.read(file, maximumBytes: 0).isEmpty)
        await #expect(throws: NativeSelectedFileError.tooLarge) {
            try await files.read(file, maximumBytes: -1)
        }
        try bytes.write(to: file, options: .atomic)
        await #expect(throws: NativeSelectedFileError.tooLarge) {
            try await files.read(file, maximumBytes: 0)
        }
        #expect(try await files.read(file, maximumBytes: bytes.count) == bytes)
    }

    @Test func aFolderBookmarkRestoresTheDestinationAndOnlyReplacesTheNamedExport() async throws {
        let folder = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let bookmark = try await files.bookmark(folder)
        let destination = try await files.resolve(bookmark)
        let first = Data("first".utf8)
        let second = Data("second".utf8)
        try files.writeVerified(first, in: destination, named: "book.csv")
        let file = folder.appending(path: "book.csv")
        #expect(try Data(contentsOf: file) == first)
        try files.writeVerified(second, in: destination, named: "book.csv")
        #expect(try Data(contentsOf: file) == second)
        let child = folder.appending(path: "child", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: child, withIntermediateDirectories: false)
        for name in ["", ".", "..", "../book.csv", "a/book.csv"] {
            #expect(throws: NativeSelectedFileError.unsupported) {
                try files.writeVerified(first, in: child, named: name)
            }
        }
        #expect(try Data(contentsOf: file) == second)
    }
}
