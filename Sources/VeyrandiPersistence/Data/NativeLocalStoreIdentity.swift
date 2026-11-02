public import Foundation
import VeyrandiCore

/// The durable identity of one local store root. The file lives beside the stores it names, so it is kept and lost
/// together with them. A stores root without this file fails closed: new identifiers would orphan its ledger.
public struct NativeLocalStoreIdentity: Codable, Hashable, Sendable {
    static let filename = "local-identity.json"
    private static let format = "veyrandi-local-store-identity"
    private let format: String
    public let spaceID: UUID
    public let deviceID: UUID
    public let ownerID: UUID

    /// Reads the identity of `root`. Creates one only when `root` holds no store yet.
    public static func loadOrCreate(root: URL) throws -> Self {
        let url = root.appending(path: filename)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        if FileManager.default.fileExists(atPath: url.path) {
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize
            guard let size, size <= 4 * 1024 else { throw LedgerPersistenceError.invalidArchive }
            let bytes = try Data(contentsOf: url)
            let value = try JSONDecoder().decode(Self.self, from: bytes)
            guard value.format == format, try encoder.encode(value) == bytes else {
                throw LedgerPersistenceError.invalidArchive
            }
            return value
        }
        try FileManager.default.createDirectory(
            at: root, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        let existing = try FileManager.default.contentsOfDirectory(atPath: root.path)
        // Restored books keep their stores under books/, so that folder also marks an existing root.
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
