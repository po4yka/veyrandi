import Foundation
import VeyrandiApplication

/// Reads the snapshot that the host app wrote. Extensions and intents never write it.
enum SystemSurfaceSnapshotReader {
    /// The shared container, or nil when the build has no App Group entitlement, such as an unsigned build.
    static func containerURL() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SystemSurfaceSnapshotFile.appGroup)
    }

    /// The current snapshot, or nil when none is written, the data is protected, or the file is not valid.
    static func read() -> SystemSurfaceSnapshot? {
        guard let container = containerURL(),
            let data = try? Data(contentsOf: SystemSurfaceSnapshotFile.url(in: container))
        else { return nil }
        return try? SystemSurfaceSnapshotFile.decode(data)
    }
}
