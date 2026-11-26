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
        return try JSONDecoder().decode(NativeSyncStateWire.self, from: Data(contentsOf: url)).value()
    }

    public func save(_ state: NativeSyncState, spaceID: SpaceID) throws {
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(NativeSyncStateWire(state)).write(
            to: file(spaceID), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    public func remove(spaceID: SpaceID) throws {
        let url = file(spaceID)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        try FileManager.default.removeItem(at: url)
    }

    private func file(_ spaceID: SpaceID) -> URL {
        directory.appending(path: spaceID.rawValue.uuidString + ".json")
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
        format = "veyrandi-sync-state-6"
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
        guard format == "veyrandi-sync-state-6" else { throw LedgerPersistenceError.invalidArchive }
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
