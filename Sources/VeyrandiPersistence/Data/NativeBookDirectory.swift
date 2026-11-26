import Foundation

enum NativeBookDirectory {
    static func create(_ url: URL, withParents: Bool) throws {
        try FileManager.default.createDirectory(
            at: url, withIntermediateDirectories: withParents,
            attributes: [
                .posixPermissions: 0o700,
                .protectionKey: FileProtectionType.completeUntilFirstUserAuthentication,
            ])
    }

    static func protectSQLite(at url: URL) throws {
        #if os(iOS)
            for suffix in ["", "-wal", "-shm"] {
                let path = url.path + suffix
                guard FileManager.default.fileExists(atPath: path) else { continue }
                let attributes = try FileManager.default.attributesOfItem(atPath: path)
                if let value = attributes[.protectionKey] as? FileProtectionType, value != .none { continue }
                try FileManager.default.setAttributes(
                    [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: path)
            }
        #endif
    }
}
