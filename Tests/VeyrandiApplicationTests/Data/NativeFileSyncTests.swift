import Foundation
import Testing
import VeyrandiApplication
import VeyrandiPersistence

@Suite("Encrypted file sync in a folder of the person")
struct NativeFileSyncTests {
    private let sync = NativeFileSync(files: NativeSelectedFiles())
    private let folder = FileManager.default.temporaryDirectory.appending(path: "filesync-\(UUID().uuidString)")

    @Test("The first upload writes the file and remembers what it wrote")
    func firstUpload() async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let state = try await sync.upload(
            Data("one".utf8), to: folder, after: nil, at: Date(timeIntervalSince1970: 1))
        #expect(try Data(contentsOf: folder.appending(path: NativeFileSync.fileName)) == Data("one".utf8))
        #expect(await sync.status(in: folder, after: state) == .upToDate)
    }

    @Test("A file that another device changed is a conflict: no blind overwrite")
    func conflict() async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let mine = try await sync.upload(Data("one".utf8), to: folder, after: nil, at: Date())
        try Data("other device".utf8).write(to: folder.appending(path: NativeFileSync.fileName))
        #expect(await sync.status(in: folder, after: mine) == .changedElsewhere)
        await #expect(throws: NativeFileSyncError.changedElsewhere) {
            _ = try await sync.upload(Data("two".utf8), to: folder, after: mine, at: Date())
        }
        #expect(try Data(contentsOf: folder.appending(path: NativeFileSync.fileName)) == Data("other device".utf8))
        let replaced = try await sync.upload(
            Data("two".utf8), to: folder, after: mine, at: Date(), replacing: true)
        #expect(await sync.status(in: folder, after: replaced) == .upToDate)
    }

    @Test("A missing file is its own state, and an upload makes it again")
    func missing() async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let mine = try await sync.upload(Data("one".utf8), to: folder, after: nil, at: Date())
        try FileManager.default.removeItem(at: folder.appending(path: NativeFileSync.fileName))
        #expect(await sync.status(in: folder, after: mine) == .missing)
        _ = try await sync.upload(Data("two".utf8), to: folder, after: mine, at: Date())
    }
}
