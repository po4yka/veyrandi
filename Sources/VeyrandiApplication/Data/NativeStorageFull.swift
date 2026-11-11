public import Foundation

/// Finds a save that failed because the device storage is full: the file system, or SQLite under SwiftData.
public enum NativeStorageFull {
    /// SQLITE_FULL.
    private static let sqliteFull = 13

    public static func matches(_ error: any Error) -> Bool { matches(error as NSError, depth: 0) }

    private static func matches(_ error: NSError, depth: Int) -> Bool {
        guard depth < 8 else { return false }
        switch (error.domain, error.code) {
        case (NSCocoaErrorDomain, NSFileWriteOutOfSpaceError), (NSPOSIXErrorDomain, Int(ENOSPC)),
            ("NSSQLiteErrorDomain", sqliteFull):
            return true
        default: break
        }
        if let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError, matches(underlying, depth: depth + 1) {
            return true
        }
        let detailed = error.userInfo["NSDetailedErrors"] as? [NSError] ?? []
        return detailed.contains { matches($0, depth: depth + 1) }
    }
}
