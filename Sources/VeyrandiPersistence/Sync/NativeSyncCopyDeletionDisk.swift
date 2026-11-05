public import Foundation
public import VeyrandiApplication
import VeyrandiCore

/// The unsettled copies of deleted spaces, next to the sync state. It holds identities, the space name and
/// outcomes, no records.
public actor NativeSyncCopyDeletionDisk: NativeSyncCopyDeletionStore {
    private let directory: URL
    private var file: URL { directory.appending(path: "copy-deletions.json") }

    public init(root: URL) {
        directory = root.appending(path: "sync", directoryHint: .isDirectory)
    }

    public func all() throws -> [NativeSyncCopyDeletion] {
        guard FileManager.default.fileExists(atPath: file.path) else { return [] }
        return try JSONDecoder().decode([Wire].self, from: Data(contentsOf: file)).map { try $0.value() }
    }

    public func save(_ deletion: NativeSyncCopyDeletion) throws {
        var current = try all().filter { $0.operationID != deletion.operationID }
        current.append(deletion)
        try write(current)
    }

    public func remove(operationID: UUID) throws {
        try write(try all().filter { $0.operationID != operationID })
    }

    private func write(_ deletions: [NativeSyncCopyDeletion]) throws {
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        let sorted = deletions.sorted { $0.operationID.uuidString < $1.operationID.uuidString }
        try JSONEncoder().encode(sorted.map(Wire.init)).write(
            to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    private struct Wire: Codable {
        let operation: UUID
        let space: UUID
        let name: String
        let account: String?
        let iCloud: String
        let localSyncRemoved: Bool

        init(_ value: NativeSyncCopyDeletion) {
            operation = value.operationID
            space = value.spaceID.rawValue
            name = value.spaceName
            account = value.account
            iCloud = value.iCloud.rawValue
            localSyncRemoved = value.localSyncRemoved
        }

        func value() throws -> NativeSyncCopyDeletion {
            guard let outcome = NativeSyncCopyOutcome(rawValue: iCloud) else {
                throw LedgerPersistenceError.invalidArchive
            }
            return .init(
                operationID: operation, spaceID: SpaceID(space), spaceName: name, account: account, iCloud: outcome,
                localSyncRemoved: localSyncRemoved)
        }
    }
}
