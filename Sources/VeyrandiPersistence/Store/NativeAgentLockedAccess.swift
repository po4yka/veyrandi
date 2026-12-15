public import Foundation

public struct NativeAgentLockedAccess: Sendable {
    private static let parts = ["api-grants.json", "Usage", "Proposals", "Imports", "AgentOperations"]

    private let folder: URL

    public init(folder: URL) { self.folder = folder }

    private var marker: URL { folder.appending(path: "locked-access") }

    public var isAllowed: Bool { FileManager.default.fileExists(atPath: marker.path) }

    func write(_ data: Data, to file: URL) throws {
        let allowed = isAllowed
        try data.write(
            to: file,
            options: [.atomic, allowed ? .completeFileProtectionUntilFirstUserAuthentication : .completeFileProtection])
        if isAllowed != allowed { try protect(file, isAllowed ? .completeUntilFirstUserAuthentication : .complete) }
    }

    public func allow(_ allowed: Bool) throws {
        if allowed {
            try mark()
            try protect(.completeUntilFirstUserAuthentication)
        } else if isAllowed {
            try FileManager.default.removeItem(at: marker)
            do {
                try protect(.complete)
            } catch {
                let failure = error
                try mark()
                try protect(.completeUntilFirstUserAuthentication)
                throw failure
            }
        }
    }

    private func mark() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var file = marker
        try Data().write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try file.setResourceValues(values)
    }

    private func protect(_ level: URLFileProtection) throws {
        for part in Self.parts {
            let url = folder.appending(path: part)
            let below = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.isRegularFileKey])
            for case let file as URL in [url] + (below?.allObjects ?? []) where file.pathExtension != "lock" {
                do {
                    guard try file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { continue }
                    try protect(file, level)
                } catch CocoaError.fileReadNoSuchFile, CocoaError.fileNoSuchFile {
                    continue
                }
            }
        }
    }

    private func protect(_ file: URL, _ level: URLFileProtection) throws {
        guard try NativeBookDirectory.supportsFileProtection(at: folder) else { return }
        try (file as NSURL).setResourceValue(level.rawValue, forKey: .fileProtectionKey)
    }
}
