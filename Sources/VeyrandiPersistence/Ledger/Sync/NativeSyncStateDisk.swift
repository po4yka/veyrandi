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
        guard FileManager.default.fileExists(atPath: directory.path) else { return nil }
        return try LedgerStoreGate.forStore(url).withLock {
            do {
                return try JSONDecoder().decode(NativeCloudCopyTarget.self, from: Data(contentsOf: url))
            } catch CocoaError.fileReadNoSuchFile {
                return nil
            }
        }
    }

    public func setCopyTarget(_ target: NativeCloudCopyTarget?, spaceID: SpaceID) throws {
        let url = binding(spaceID)
        if target != nil { try prepareDirectory() }
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        try LedgerStoreGate.forStore(url).withLock {
            if let target {
                try JSONEncoder().encode(target).write(
                    to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            } else if FileManager.default.fileExists(atPath: url.path) {
                try FileManager.default.removeItem(at: url)
            }
        }
    }

    private func binding(_ spaceID: SpaceID) -> URL {
        directory.appending(path: spaceID.rawValue.uuidString + ".copy")
    }

    public func read(spaceID: SpaceID) throws -> NativeSyncState? {
        let url = file(spaceID)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try LedgerStoreGate.forStore(url).withLock {
            try NativeSyncRows(url: url).load().state?.value()
        }
    }

    public func save(_ state: NativeSyncState, spaceID: SpaceID) throws {
        try prepareDirectory()
        let url = file(spaceID)
        try LedgerStoreGate.forStore(url).withLock {
            let rows = try NativeSyncRows(url: url)
            let retired = try rows.markers()
            try rows.save(.init(retired: retired, state: NativeSyncStateWire(retired.filter(state, spaceID: spaceID))))
        }
    }

    func retirePayloads(in book: LedgerBook) throws {
        guard !book.execution.purgedEventIDs.isEmpty else { return }
        try prepareDirectory()
        let url = file(book.spaceID)
        try LedgerStoreGate.forStore(url).withLock {
            let rows = try NativeSyncRows(url: url)
            var stored = try rows.load()
            let retired = Retired(
                events: stored.retired.events.union(book.execution.purgedEventIDs.map(\.rawValue)),
                operations: stored.retired.operations.union(book.execution.purgedOperationIDs))
            guard retired != stored.retired else { return }
            stored.retired = retired
            stored.state = try stored.state.map {
                try NativeSyncStateWire(retired.filter($0.value(), spaceID: book.spaceID))
            }
            try rows.save(stored)
        }
    }

    private func prepareDirectory() throws {
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
    }

    public func remove(spaceID: SpaceID, deletingBook: Bool) throws {
        let url = file(spaceID)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        try LedgerStoreGate.forStore(url).withLock {
            if !deletingBook {
                let rows = try NativeSyncRows(url: url)
                let retired = try rows.markers()
                if !retired.events.isEmpty {
                    try rows.save(.init(retired: retired, state: nil))
                    return
                }
            }
            for file in NativeLocalBookStore.files(of: url) where FileManager.default.fileExists(atPath: file.path) {
                try FileManager.default.removeItem(at: file)
            }
        }
    }

    private func file(_ spaceID: SpaceID) -> URL {
        directory.appending(path: spaceID.rawValue.uuidString + ".sqlite")
    }
}

struct SyncFile: Codable {
    var retired = Retired()
    var state: NativeSyncStateWire?
}

struct Retired: Codable, Equatable {
    var events: Set<UUID> = []
    var operations: Set<UUID> = []

    func filter(_ state: NativeSyncState, spaceID: SpaceID) throws -> NativeSyncState {
        guard !state.held.isEmpty, !events.isEmpty else { return state }
        let book = try LedgerBook(
            spaceID: spaceID, execution: .init(purgedEventIDs: Set(events.map(EntityID<LedgerEvent>.init))))
        var clean = state
        clean.held = state.held.filter {
            if operations.contains($0.operationID) { return false }
            guard let command = NativeSyncPayloadWire.decodeHeld($0.payload, known: []) else { return true }
            return !book.referencesPurgedEvent(command)
        }
        let removed = Set(state.held.map(\.operationID)).subtracting(clean.held.map(\.operationID))
        clean.conflicts.removeAll { removed.contains($0.operationID) }
        return clean
    }
}

struct NativeSyncStateWire: Codable {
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
    var uploaded: [UUID]
    var received: [UUID]
    var unreadable: [UUID]
    let token: Data?
    var held: [Command]
    var conflicts: [Conflict]
    var dismissed: [UUID]
    let lastSync: Date?
    let deviceID: UUID
    let devices: [NativeSyncDevice]
    let awaiting: [NativeSyncDevice]
    let contested: [UUID]
    let keyWaits: [Int: Int]
    let salt: Data?
    let notices: [NativeSyncNotice]
    let zoneOffset: Int

    init(_ value: NativeSyncState) {
        format = "veyrandi-sync-state-10"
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
        awaiting = value.awaiting
        contested = value.contested.sorted { $0.uuidString < $1.uuidString }
        keyWaits = value.keyWaits
        salt = value.salt
        notices = value.notices.sorted { $0.rawValue < $1.rawValue }
        zoneOffset = value.zoneOffset
    }

    func value() throws -> NativeSyncState {
        guard format == "veyrandi-sync-state-10" else { throw LedgerPersistenceError.invalidArchive }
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
            awaiting: awaiting, contested: Set(contested), keyWaits: keyWaits, salt: salt,
            notices: Set(notices), zoneOffset: zoneOffset)
    }
}
