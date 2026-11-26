import Foundation

enum NativeBookDirectory {
    static func create(_ url: URL, withParents: Bool) throws {
        try FileManager.default.createDirectory(
            at: url, withIntermediateDirectories: withParents,
            attributes: [
                .posixPermissions: 0o700,
                .protectionKey: FileProtectionType.completeUntilFirstUserAuthentication,
            ])
        #if os(iOS)
            try ensureFileProtection(at: url)
        #endif
    }

    static func protectSQLite(at url: URL) throws {
        #if os(iOS)
            for suffix in ["", "-wal", "-shm"] {
                let path = url.path + suffix
                guard FileManager.default.fileExists(atPath: path) else { continue }
                try ensureFileProtection(at: URL(filePath: path))
            }
        #endif
    }

    #if os(iOS)
        private static func ensureFileProtection(at url: URL) throws {
            var file = url
            file.removeCachedResourceValue(forKey: .fileProtectionKey)
            if try hasFileProtection(file.resourceValues(forKeys: [.fileProtectionKey]).fileProtection) { return }
            try (file as NSURL).setResourceValue(
                URLFileProtection.completeUntilFirstUserAuthentication.rawValue, forKey: .fileProtectionKey)
            file.removeCachedResourceValue(forKey: .fileProtectionKey)
            guard try hasFileProtection(file.resourceValues(forKeys: [.fileProtectionKey]).fileProtection) else {
                throw CocoaError(.fileWriteNoPermission)
            }
        }

        static func hasFileProtection(_ protection: URLFileProtection?) -> Bool {
            protection != nil && protection != URLFileProtection.none
        }
    #endif
}
