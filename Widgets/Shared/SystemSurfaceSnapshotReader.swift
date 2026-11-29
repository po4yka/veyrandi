import Foundation
import VeyrandiApplication

enum SystemSurfaceSnapshotReader {
    static func containerURL() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SystemSurfaceSnapshotFile.appGroup)
    }

    static func read() -> SystemSurfaceSnapshot? {
        guard let container = containerURL() else { return nil }
        do {
            return try SystemSurfaceSnapshotFile.decode(Data(contentsOf: SystemSurfaceSnapshotFile.url(in: container)))
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        } catch {
            NativeFailureLog.record("widget snapshot read", error)
            return nil
        }
    }
}
