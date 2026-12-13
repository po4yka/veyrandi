public import Foundation
public import VeyrandiApplication

extension NativeSelectedFiles: NativeFileSyncAccess {
    public func replaceSync(_ sealed: Data, in folder: URL, after state: NativeFileSyncState?, replacing: Bool) throws {
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        let url = folder.appending(path: NativeFileSync.fileName)
        var failure: NSError?
        var written: (any Error)?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &failure) { url in
            do {
                if !replacing, FileManager.default.fileExists(atPath: url.path) {
                    guard let state else { throw NativeFileSyncError.changedElsewhere }
                    let current: Data
                    do {
                        current = try Data(contentsOf: url)
                    } catch {
                        throw NativeFileSyncError.unreadable
                    }
                    try NativeFileSync.requireCurrent(current, after: state)
                }
                try sealed.write(to: url, options: .atomic)
            } catch { written = error }
        }
        if let error = failure ?? written { throw error }
    }

    public func readSync(in folder: URL) -> NativeFileSyncContent {
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        let url = folder.appending(path: NativeFileSync.fileName)
        var result = NativeFileSyncContent.unreadable
        var failure: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &failure) { url in
            do {
                result = .data(try Data(contentsOf: url))
            } catch {
                if !FileManager.default.fileExists(atPath: url.path) {
                    result = .missing
                } else {
                    NativeFailureLog.record("Sync file reading", error)
                }
            }
        }
        if let failure, failure.domain == NSCocoaErrorDomain, failure.code == NSFileReadNoSuchFileError {
            return .missing
        }
        return result
    }
}
