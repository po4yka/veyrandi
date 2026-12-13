public import Foundation
public import VeyrandiApplication

public struct NativeSelectedFiles: NativeSelectedFileReading, NativeSpreadsheetFiles {
    public init() {}

    @concurrent
    public func read(_ url: URL, maximumBytes: Int) async throws -> Data {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        try Task.checkCancellation()
        let attributes = try url.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey])
        guard attributes.isDirectory != true, let size = attributes.fileSize else {
            throw NativeSelectedFileError.unsupported
        }
        guard size <= maximumBytes, maximumBytes >= 0 else { throw NativeSelectedFileError.tooLarge }
        let file = try FileHandle(forReadingFrom: url)
        defer {
            do { try file.close() } catch { NativeFailureLog.record("close selected file", error) }
        }
        var data = Data()
        while let block = try file.read(upToCount: 64 * 1024), !block.isEmpty {
            try Task.checkCancellation()
            guard block.count <= maximumBytes - data.count else { throw NativeSelectedFileError.tooLarge }
            data.append(block)
        }
        try Task.checkCancellation()
        return data
    }

    @concurrent
    public func bookmark(_ folder: URL) async throws -> Data {
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        guard try folder.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true else {
            throw NativeSelectedFileError.unsupported
        }
        return try folder.bookmarkData()
    }

    @concurrent
    public func resolve(_ bookmark: Data) async throws -> URL {
        var stale = false
        return try URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &stale)
    }

    public func writeVerified(_ data: Data, in folder: URL, named name: String) throws {
        guard !name.isEmpty, name != ".", name != "..", !name.contains("/"), !name.contains("\\"),
            !name.utf8.contains(0)
        else { throw NativeSelectedFileError.unsupported }
        let access = folder.startAccessingSecurityScopedResource()
        defer { if access { folder.stopAccessingSecurityScopedResource() } }
        let url = folder.appending(component: name)
        try Task.checkCancellation()
        try data.write(to: url, options: .atomic)
        guard try Data(contentsOf: url) == data else { throw CocoaError(.fileWriteUnknown) }
    }
}
