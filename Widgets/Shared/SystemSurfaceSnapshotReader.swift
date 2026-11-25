import Foundation
import VeyrandiApplication

enum SystemSurfaceSnapshotReader {
    static func containerURL() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SystemSurfaceSnapshotFile.appGroup)
    }

    static func read() -> SystemSurfaceSnapshot? {
        guard let container = containerURL(),
            let data = try? Data(contentsOf: SystemSurfaceSnapshotFile.url(in: container))
        else { return nil }
        return try? SystemSurfaceSnapshotFile.decode(data)
    }
}
