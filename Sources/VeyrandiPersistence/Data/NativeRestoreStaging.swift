public import Foundation
public import VeyrandiApplication

public enum NativeRestoreStaging {
    @concurrent public static func copy(from folder: URL) async throws -> NativeRestoreFile {
        let access = folder.startAccessingSecurityScopedResource()
        defer { if access { folder.stopAccessingSecurityScopedResource() } }
        let files = FileManager.default
        let directory = files.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try files.createDirectory(at: directory, withIntermediateDirectories: false)
        let copy = NativeRestoreFile(url: directory.appending(path: NativeFileSync.fileName)) {
            do { try FileManager.default.removeItem(at: directory) } catch {
                NativeFailureLog.record("restore copy removal", error)
            }
        }
        try Task.checkCancellation()
        try files.copyItem(at: folder.appending(path: NativeFileSync.fileName), to: copy.url)
        try Task.checkCancellation()
        return copy
    }
}
