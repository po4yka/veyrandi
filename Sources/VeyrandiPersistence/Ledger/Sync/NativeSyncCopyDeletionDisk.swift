public import Foundation
public import VeyrandiApplication
import VeyrandiCore

public actor NativeSyncCopyDeletionDisk: NativeSyncCopyDeletionStore {
    private let directory: URL
    private var file: URL { directory.appending(path: "copy-deletions.json") }

    public init(root: URL) {
        directory = root.appending(path: "sync", directoryHint: .isDirectory)
    }

    public func all() throws -> [NativeSyncCopyDeletion] {
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        return try LedgerStoreGate.forStore(file).withLock { try load() }
    }

    public func save(_ deletion: NativeSyncCopyDeletion) throws {
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        try LedgerStoreGate.forStore(file).withLock {
            var current = try load().filter { $0.operationID != deletion.operationID }
            current.append(deletion)
            try write(current)
        }
    }

    public func remove(operationID: UUID) throws {
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        try LedgerStoreGate.forStore(file).withLock {
            try write(try load().filter { $0.operationID != operationID })
        }
    }

    private func load() throws -> [NativeSyncCopyDeletion] {
        do {
            return try JSONDecoder().decode([Wire].self, from: Data(contentsOf: file)).map { try $0.value() }
        } catch CocoaError.fileReadNoSuchFile {
            return []
        }
    }

    private func write(_ deletions: [NativeSyncCopyDeletion]) throws {
        let sorted = deletions.sorted { $0.operationID.uuidString < $1.operationID.uuidString }
        try JSONEncoder().encode(sorted.map(Wire.init)).write(
            to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    private struct Wire: Codable {
        let operation: UUID
        let space: UUID
        let name: String
        let target: NativeCloudCopyTarget?
        let iCloud: String
        let localSyncRemoved: Bool

        init(_ value: NativeSyncCopyDeletion) {
            operation = value.operationID
            space = value.spaceID.rawValue
            name = value.spaceName
            target = value.target
            iCloud = value.iCloud.rawValue
            localSyncRemoved = value.localSyncRemoved
        }

        func value() throws -> NativeSyncCopyDeletion {
            guard let outcome = NativeSyncCopyOutcome(rawValue: iCloud) else {
                throw LedgerPersistenceError.invalidArchive
            }
            return .init(
                operationID: operation, spaceID: SpaceID(space), spaceName: name, target: target, iCloud: outcome,
                localSyncRemoved: localSyncRemoved)
        }
    }
}
