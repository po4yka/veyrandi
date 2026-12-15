import Foundation
#if os(macOS)
    import Security
#endif
import VeyrandiApplication

enum SystemSurfaceSnapshotReader {
    static func containerURL() -> URL? {
        let group = SystemSurfaceSnapshotFile.appGroup
        #if os(macOS)
            guard let task = SecTaskCreateFromSelf(nil),
                let groups = SecTaskCopyValueForEntitlement(
                    task, "com.apple.security.application-groups" as CFString, nil)
                    as? [String], groups.contains(group)
            else { return nil }
            return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?
                .appending(path: "Mac", directoryHint: .isDirectory)
        #else
            return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
        #endif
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
