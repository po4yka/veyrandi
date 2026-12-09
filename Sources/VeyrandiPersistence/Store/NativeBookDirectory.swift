import Foundation

enum NativeBookDirectory {
    static func create(_ url: URL, withParents: Bool) throws {
        try FileManager.default.createDirectory(
            at: url, withIntermediateDirectories: withParents,
            attributes: [
                .posixPermissions: 0o700,
                .protectionKey: FileProtectionType.completeUntilFirstUserAuthentication,
            ])
        try ensureFileProtection(at: url)
    }

    static func protectSQLite(at url: URL) throws {
        for suffix in ["", "-wal", "-shm"] {
            let path = url.path + suffix
            guard FileManager.default.fileExists(atPath: path) else { continue }
            do {
                try ensureFileProtection(at: URL(filePath: path))
            } catch CocoaError.fileReadNoSuchFile where !suffix.isEmpty {
                continue
            }
        }
    }

    static func supportsFileProtection(at url: URL) throws -> Bool {
        #if os(macOS)
            let values = try url.resourceValues(forKeys: [.volumeSupportsFileProtectionKey])
            return values.allValues[.volumeSupportsFileProtectionKey] as? Bool == true
        #else
            true
        #endif
    }

    private static func ensureFileProtection(at url: URL) throws {
        guard try supportsFileProtection(at: url) else { return }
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
}
