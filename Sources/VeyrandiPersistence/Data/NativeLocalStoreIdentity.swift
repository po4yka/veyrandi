public import Foundation
import VeyrandiCore

public struct NativeLocalStoreIdentity: Codable, Hashable, Sendable {
    static let filename = "local-identity.json"
    private static let format = "veyrandi-local-store-identity"
    private let format: String
    public let spaceID: UUID
    public let deviceID: UUID
    public let ownerID: UUID

    public static func loadOrCreate(root: URL, createIfMissing: Bool = true) throws -> Self {
        let url = root.appending(path: filename)
        if FileManager.default.fileExists(atPath: url.path) { return try read(url) }
        guard createIfMissing else { throw LedgerPersistenceError.readOnly }
        try NativeBookDirectory.create(root, withParents: true)
        return try LedgerStoreGate.forStore(url).criticalSection.withLock { _ in
            if FileManager.default.fileExists(atPath: url.path) { return try read(url) }
            return try create(at: url, root: root)
        }
    }

    private static func read(_ url: URL) throws -> Self {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize
        guard let size, size <= 4 * 1024 else { throw LedgerPersistenceError.invalidArchive }
        let bytes = try Data(contentsOf: url)
        let value = try JSONDecoder().decode(Self.self, from: bytes)
        guard value.format == format, try NativeStoredJSON.matches(bytes, encoded: encoder.encode(value)) else {
            throw LedgerPersistenceError.invalidArchive
        }
        return value
    }

    private static func create(at url: URL, root: URL) throws -> Self {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        let existing = try FileManager.default.contentsOfDirectory(atPath: root.path)
        guard !existing.contains(where: { $0.contains(".sqlite") || $0 == "books" }) else {
            throw DomainValidationError.invalidState("local store identity missing")
        }
        let value = Self(format: format, spaceID: UUID(), deviceID: UUID(), ownerID: UUID())
        try encoder.encode(value).write(
            to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        return value
    }
}
