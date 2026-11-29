import Foundation
import VeyrandiApplication

enum NativeSyncTemporaryFile {
    static func remove(_ url: URL) {
        do {
            try FileManager.default.removeItem(at: url)
        } catch let error as CocoaError where error.code == .fileNoSuchFile {
            return
        } catch {
            NativeFailureLog.record("sync temporary file removal", error)
        }
    }

    static func close(_ handle: FileHandle) {
        do {
            try handle.close()
        } catch {
            NativeFailureLog.record("sync file handle close", error)
        }
    }
}
