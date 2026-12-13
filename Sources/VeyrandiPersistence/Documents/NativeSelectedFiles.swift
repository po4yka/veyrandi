public import Foundation
public import VeyrandiApplication

public struct NativeSelectedFiles: NativeSelectedFileReading, NativeSpreadsheetFiles {
    public init() {}

    @concurrent
    public func read(_ url: URL, maximumBytes: Int) async throws -> Data {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        try Task.checkCancellation()
        var selected = url
        selected.removeCachedResourceValue(forKey: .isRegularFileKey)
        guard try selected.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw NativeSelectedFileError.unsupported
        }
        let file = try FileHandle(forReadingFrom: url)
        defer {
            do { try file.close() } catch { NativeFailureLog.record("close selected file", error) }
        }
        let size = try file.seekToEnd()
        guard maximumBytes >= 0, size <= UInt64(maximumBytes) else { throw NativeSelectedFileError.tooLarge }
        try file.seek(toOffset: 0)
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
