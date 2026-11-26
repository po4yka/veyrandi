public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public actor NativeSyncStateDisk: NativeSyncStateStore {
    private let directory: URL

    public init(root: URL) {
        directory = root.appending(path: "sync", directoryHint: .isDirectory)
    }

    public func copyTarget(spaceID: SpaceID) throws -> NativeCloudCopyTarget? {
        let url = binding(spaceID)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode(NativeCloudCopyTarget.self, from: Data(contentsOf: url))
    }

    public func setCopyTarget(_ target: NativeCloudCopyTarget?, spaceID: SpaceID) throws {
        let url = binding(spaceID)
        if let target {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try JSONEncoder().encode(target).write(
                to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } else if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    private func binding(_ spaceID: SpaceID) -> URL {
        directory.appending(path: spaceID.rawValue.uuidString + ".copy")
    }

    public func read(spaceID: SpaceID) throws -> NativeSyncState? {
        let url = file(spaceID)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode(SyncFile.self, from: Data(contentsOf: url)).state?.value()
    }

    public func save(_ state: NativeSyncState, spaceID: SpaceID) throws {
        try prepareDirectory()
        try update(file(spaceID)) { url in
            let retired = try Self.markers(at: url)
            try Self.write(state, retired: retired, spaceID: spaceID, at: url)
        }
    }

    func retirePayloads(in book: LedgerBook) throws {
        guard !book.execution.purgedEventIDs.isEmpty else { return }
        try prepareDirectory()
        try update(file(book.spaceID)) { path in
            let stored =
                FileManager.default.fileExists(atPath: path.path)
                ? try JSONDecoder().decode(SyncFile.self, from: Data(contentsOf: path)) : SyncFile()
            let retired = Retired(
                events: stored.retired.events.union(book.execution.purgedEventIDs.map(\.rawValue)),
                operations: stored.retired.operations.union(book.execution.purgedOperationIDs))
            guard retired != stored.retired else { return }
            try Self.write(stored.state?.value(), retired: retired, spaceID: book.spaceID, at: path)
        }
    }

    private func prepareDirectory() throws {
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
    }

    private static func markers(at url: URL) throws -> Retired {
        struct Header: Decodable { let retired: Retired }
        guard FileManager.default.fileExists(atPath: url.path) else { return .init() }
        return try JSONDecoder().decode(Header.self, from: Data(contentsOf: url)).retired
    }

    private static func write(_ state: NativeSyncState?, retired: Retired, spaceID: SpaceID, at url: URL) throws {
        let cleaned = try state.map { try NativeSyncStateWire(retired.filter($0, spaceID: spaceID)) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(SyncFile(retired: retired, state: cleaned)).write(
            to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    public func remove(spaceID: SpaceID, deletingBook: Bool) throws {
        let url = file(spaceID)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        try update(url) { path in
            guard FileManager.default.fileExists(atPath: path.path) else { return }
            if !deletingBook {
                let retired = try Self.markers(at: path)
                if !retired.events.isEmpty {
                    try Self.write(nil, retired: retired, spaceID: spaceID, at: path)
                    return
                }
            }
            try FileManager.default.removeItem(at: path)
        }
    }

    private func update(_ url: URL, _ body: (URL) throws -> Void) throws {
        var error: NSError?
        var result: Result<Void, any Error>?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forMerging, error: &error) { path in
            result = Result { try body(path) }
        }
        if let error { throw error }
        guard let result else { throw LedgerPersistenceError.invalidArchive }
        try result.get()
    }

    private func file(_ spaceID: SpaceID) -> URL {
        directory.appending(path: spaceID.rawValue.uuidString + ".json")
    }
}

private struct SyncFile: Codable {
    var retired = Retired()
    var state: NativeSyncStateWire?
}

private struct Retired: Codable, Equatable {
    var events: Set<UUID> = []
    var operations: Set<UUID> = []

    func filter(_ state: NativeSyncState, spaceID: SpaceID) throws -> NativeSyncState {
        guard !state.held.isEmpty, !events.isEmpty else { return state }
        let book = try LedgerBook(
            spaceID: spaceID, execution: .init(purgedEventIDs: Set(events.map(EntityID<LedgerEvent>.init))))
        var clean = state
        clean.held = state.held.filter {
            if operations.contains($0.operationID) { return false }
            guard let command = try? NativeSyncPayloadWire.decode($0.payload, known: []) else { return true }
            return !book.referencesPurgedEvent(command)
        }
        let removed = Set(state.held.map(\.operationID)).subtracting(clean.held.map(\.operationID))
        clean.conflicts.removeAll { removed.contains($0.operationID) }
        return clean
    }
}

private struct NativeSyncStateWire: Codable {
    struct Command: Codable {
        let operation: UUID
        let order: UInt64
        let committed: Date
        let payload: Data
    }
    struct Conflict: Codable {
        let operation: UUID
        let origin: String
        let committed: Date
    }
    let format: String
    let uploaded: [UUID]
    let received: [UUID]
    let unreadable: [UUID]
    let token: Data?
    let held: [Command]
    let conflicts: [Conflict]
    let dismissed: [UUID]
    let lastSync: Date?
    let deviceID: UUID
    let devices: [NativeSyncDevice]
    let clearedRemoval: Bool
    let keyWaits: [Int: Int]

    init(_ value: NativeSyncState) {
        format = "veyrandi-sync-state-7"
        uploaded = value.uploaded.sorted { $0.uuidString < $1.uuidString }
        received = value.received.sorted { $0.uuidString < $1.uuidString }
        unreadable = value.unreadable.sorted { $0.uuidString < $1.uuidString }
        token = value.token
        held = value.held.map {
            .init(operation: $0.operationID, order: $0.order, committed: $0.committedAt, payload: $0.payload)
        }
        conflicts = value.conflicts.map {
            .init(operation: $0.operationID, origin: $0.origin.rawValue, committed: $0.committedAt)
        }
        dismissed = value.dismissed.sorted { $0.uuidString < $1.uuidString }
        lastSync = value.lastSync
        deviceID = value.deviceID
        devices = value.devices.sorted { $0.id.uuidString < $1.id.uuidString }
        clearedRemoval = value.clearedRemoval
        keyWaits = value.keyWaits
    }

    func value() throws -> NativeSyncState {
        guard format == "veyrandi-sync-state-7" else { throw LedgerPersistenceError.invalidArchive }
        return .init(
            uploaded: Set(uploaded), received: Set(received), unreadable: Set(unreadable), token: token,
            held: held.map {
                .init(operationID: $0.operation, order: $0.order, committedAt: $0.committed, payload: $0.payload)
            },
            conflicts: try conflicts.map { conflict in
                guard let origin = NativeSyncConflict.Origin(rawValue: conflict.origin) else {
                    throw LedgerPersistenceError.invalidArchive
                }
                return .init(operationID: conflict.operation, origin: origin, committedAt: conflict.committed)
            },
            dismissed: Set(dismissed), lastSync: lastSync, deviceID: deviceID, devices: devices,
            clearedRemoval: clearedRemoval, keyWaits: keyWaits)
    }
}
