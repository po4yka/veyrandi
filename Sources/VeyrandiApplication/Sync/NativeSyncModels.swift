public import Foundation
public import VeyrandiCore

public enum NativeSyncError: Error, Equatable, Sendable {
    case accountUnavailable
    case relatedConflict(NativeRelatedConflict)
    case operationConflict
    case alreadyEnabled
    case notEnabled
    case wrongRecoveryKit
    case otherBook
    case damaged
    case missingKey
    case bookOnThisDevice
    case notRebuildable
    case cloudRecoveryKeyUnavailable
    case cloudCopyRemoved
    case accessEnded
    case deviceRemoved
    case storageFull
    case transport
    case keyReplaced
}

public enum NativeSyncSnapshotError: Error, Equatable, Sendable { case incomplete }

public struct NativeSyncKey: Hashable, Sendable {
    public let bytes: Data
    public init(bytes: Data) throws {
        guard bytes.count == 32 else { throw NativeSyncError.damaged }
        self.bytes = bytes
    }
}

extension NativeSyncKey: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "<redacted sync key>" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["key": "<redacted>"]) }
}

public struct NativeSyncRecoveryKit: Hashable, Sendable {
    public static let prefix = "VEYRANDI-SYNC-1"
    public let spaceID: SpaceID
    public let code: Data

    public init(spaceID: SpaceID, code: Data) throws {
        guard code.count == 32 else { throw NativeSyncError.wrongRecoveryKit }
        self.spaceID = spaceID
        self.code = code
    }

    public init(text: String) throws {
        let parts = text.filter { !$0.isWhitespace }.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0] == Self.prefix, let space = UUID(uuidString: String(parts[1])),
            let code = Data(base64Encoded: String(parts[2])), code.count == 32
        else { throw NativeSyncError.wrongRecoveryKit }
        self.spaceID = SpaceID(space)
        self.code = code
    }

    public var text: String { "\(Self.prefix):\(spaceID.rawValue.uuidString):\(code.base64EncodedString())" }
}

extension NativeSyncRecoveryKit: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "<redacted recovery kit>" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["kit": "<redacted>"]) }
}

public struct NativeSyncKeyRecord: Hashable, Sendable, Codable {
    public var generation: String { salt.map { String(format: "%02x", $0) }.joined() }
    public let salt: Data
    public let sealed: Data
    public init(salt: Data, sealed: Data) {
        self.salt = salt
        self.sealed = sealed
    }
}

public struct NativeSyncHeader: Hashable, Sendable {
    public static let format = "veyrandi-sync-command-2"
    public static let deviceFormat = "veyrandi-sync-device-1"
    public static let removalFormat = "veyrandi-sync-removal-1"
    public let spaceID: SpaceID
    public let objectID: UUID
    public let epoch: Int
    public let format: String

    public init(spaceID: SpaceID, objectID: UUID, epoch: Int = 1, format: String = Self.format) {
        self.spaceID = spaceID
        self.objectID = objectID
        self.epoch = epoch
        self.format = format
    }

    public var authenticatedData: Data {
        Data("veyrandi-sync|\(spaceID.rawValue.uuidString)|\(objectID.uuidString)|\(epoch)|\(format)".utf8)
    }
}

public struct NativeSyncEnvelope: Hashable, Sendable {
    public static let inlineLimit = 700_000
    public static let assetLimit = 64 * 1024 * 1024
    public let header: NativeSyncHeader
    public let sealed: Data
    public let creator: String?
    public let writer: String?

    public init(header: NativeSyncHeader, sealed: Data, creator: String? = nil, writer: String? = nil) throws {
        guard sealed.count <= Self.assetLimit,
            header.format == NativeSyncHeader.format || sealed.count <= Self.inlineLimit
        else {
            throw NativeSyncError.damaged
        }
        self.header = header
        self.sealed = sealed
        self.creator = creator
        self.writer = writer
    }

    private init(unchecked header: NativeSyncHeader) {
        self.header = header
        sealed = Data()
        creator = nil
        writer = nil
    }

    public static func unreadable(header: NativeSyncHeader) -> Self { .init(unchecked: header) }
}

public struct NativeSyncCommand: Codable, Hashable, Sendable {
    public let operationID: UUID
    public let order: UInt64
    public let committedAt: Date
    public let payload: Data

    public static let maximumOrder: UInt64 = 1 << 62

    public static let maximumOrderGap: UInt64 = 1 << 20

    public init(operationID: UUID, order: UInt64, committedAt: Date, payload: Data) {
        self.operationID = operationID
        self.order = order
        self.committedAt = committedAt
        self.payload = payload
    }

    public struct Position: Comparable, Sendable {
        public let order: UInt64
        public let committedAt: Date
        public let operationID: UUID

        public init(order: UInt64, committedAt: Date, operationID: UUID) {
            self.order = order
            self.committedAt = committedAt
            self.operationID = operationID
        }

        public static func < (lhs: Self, rhs: Self) -> Bool {
            if lhs.order != rhs.order { return lhs.order < rhs.order }
            if lhs.committedAt != rhs.committedAt { return lhs.committedAt < rhs.committedAt }
            return lhs.operationID.uuidString < rhs.operationID.uuidString
        }
    }

    public var position: Position { .init(order: order, committedAt: committedAt, operationID: operationID) }

    public static func precedes(_ lhs: Self, _ rhs: Self) -> Bool { lhs.position < rhs.position }
}

extension NativeSyncCommand: CustomDebugStringConvertible, CustomReflectable {
    public var debugDescription: String { "<sync command \(operationID.uuidString)>" }
    public var customMirror: Mirror { Mirror(self, children: ["operation": operationID]) }
}

public struct NativeSyncConflict: Hashable, Sendable, Identifiable {
    public enum Origin: String, Hashable, Sendable { case thisDevice, otherDevice }
    public let operationID: UUID
    public let origin: Origin
    public let committedAt: Date
    public var id: UUID { operationID }

    public init(operationID: UUID, origin: Origin, committedAt: Date) {
        self.operationID = operationID
        self.origin = origin
        self.committedAt = committedAt
    }
}

public struct NativeSyncConflictVersions: Hashable, Sendable {
    public struct Record: Hashable, Sendable {
        public let current: LedgerEvent?
        public let rejected: LedgerEvent?
        public init(current: LedgerEvent?, rejected: LedgerEvent?) {
            self.current = current
            self.rejected = rejected
        }
    }
    public let records: [Record]
    public init(records: [Record]) { self.records = records }
}

public struct NativeSyncMerge: Hashable, Sendable {
    public let held: [NativeSyncCommand]
    public var rejected: [UUID] { held.map(\.operationID) }
    public let replayed: Bool
    public init(held: [NativeSyncCommand], replayed: Bool) {
        self.held = held
        self.replayed = replayed
    }
}

public protocol NativeSyncLedger: Sendable {
    func syncCommands(spaceID: SpaceID, excluding uploaded: Set<UUID>) async throws -> [(
        command: NativeSyncCommand, events: Set<UUID>
    )]
    func merge(_ incoming: [NativeSyncCommand], held: [NativeSyncCommand], spaceID: SpaceID) async throws
        -> NativeSyncMerge
    func journalEvents(spaceID: SpaceID) async throws -> [(operationID: UUID, events: Set<UUID>)]
    func requireRebuildable(spaceID: SpaceID) async throws
    func versions(of command: NativeSyncCommand, spaceID: SpaceID) async throws -> NativeSyncConflictVersions
    func reapply(_ command: NativeSyncCommand, spaceID: SpaceID, at instant: Date) async throws
}

public protocol NativeSyncCrypto: Sendable {
    func newKey() throws -> NativeSyncKey
    func newRecoveryKit(spaceID: SpaceID) throws -> NativeSyncRecoveryKit
    func seal(_ key: NativeSyncKey, epoch: Int, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKeyRecord
    func open(_ record: NativeSyncKeyRecord, epoch: Int, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKey
    func seal(_ plaintext: Data, header: NativeSyncHeader, key: NativeSyncKey) throws -> NativeSyncEnvelope
    func open(_ envelope: NativeSyncEnvelope, key: NativeSyncKey) throws -> Data
}

public protocol NativeSyncKeyStore: Sendable {
    func key(spaceID: SpaceID) async throws -> NativeSyncKey?
    func kit(spaceID: SpaceID) async throws -> NativeSyncRecoveryKit?
    func save(_ key: NativeSyncKey, kit: NativeSyncRecoveryKit) async throws
    func epochKeys(spaceID: SpaceID) async throws -> [Int: NativeSyncKey]
    func saveEpochKey(_ key: NativeSyncKey, epoch: Int, spaceID: SpaceID) async throws
    func remove(spaceID: SpaceID) async throws
}

public struct NativeSyncDevice: Hashable, Sendable, Identifiable, Codable {
    public let id: UUID
    public let name: String
    public let lastSync: Date
    public var removed: Bool
    public let account: String
    public let participant: String?
    public var owner: String?
    public init(
        id: UUID, name: String, lastSync: Date, removed: Bool = false, account: String, participant: String? = nil,
        owner: String? = nil
    ) {
        self.id = id
        self.name = name
        self.lastSync = lastSync
        self.removed = removed
        self.account = account
        self.participant = participant
        self.owner = owner
    }
}

public struct NativeSyncDeviceIdentity: Sendable {
    public let id: UUID?
    public let name: String
    public let participant: @Sendable () async throws -> String?
    public init(
        id: UUID? = nil, name: String = "Device", participant: @escaping @Sendable () async throws -> String? = { nil }
    ) {
        self.id = id
        self.name = name
        self.participant = participant
    }
}

public struct NativeSyncState: Hashable, Sendable {
    public var uploaded: Set<UUID>
    public var received: Set<UUID>
    public var unreadable: Set<UUID>
    public var token: Data?
    public var held: [NativeSyncCommand]
    public var conflicts: [NativeSyncConflict]
    public var dismissed: Set<UUID>
    public var lastSync: Date?
    public var deviceID: UUID
    public var devices: [NativeSyncDevice]
    public var clearedRemoval: Bool
    public var keyWaits: [Int: Int]

    public init(
        uploaded: Set<UUID> = [], received: Set<UUID> = [], unreadable: Set<UUID> = [], token: Data? = nil,
        held: [NativeSyncCommand] = [], conflicts: [NativeSyncConflict] = [], dismissed: Set<UUID> = [],
        lastSync: Date? = nil, deviceID: UUID = UUID(), devices: [NativeSyncDevice] = [], clearedRemoval: Bool = false,
        keyWaits: [Int: Int] = [:]
    ) {
        self.keyWaits = keyWaits
        self.clearedRemoval = clearedRemoval
        self.deviceID = deviceID
        self.devices = devices
        self.uploaded = uploaded
        self.received = received
        self.unreadable = unreadable
        self.token = token
        self.held = held
        self.conflicts = conflicts
        self.dismissed = dismissed
        self.lastSync = lastSync
    }
}

public struct NativeCloudCopyTarget: Codable, Hashable, Sendable {
    public let account: String
    public let generation: String
    public init(account: String, generation: String) { self.account = account; self.generation = generation }
}

public protocol NativeSyncStateStore: Sendable {
    func copyTarget(spaceID: SpaceID) async throws -> NativeCloudCopyTarget?
    func setCopyTarget(_ target: NativeCloudCopyTarget?, spaceID: SpaceID) async throws
    func read(spaceID: SpaceID) async throws -> NativeSyncState?
    func save(_ state: NativeSyncState, spaceID: SpaceID) async throws
    func remove(spaceID: SpaceID, deletingBook: Bool) async throws
}

public struct NativeSyncStatus: Hashable, Sendable {
    public let enabled: Bool
    public let waitingEvents: Set<UUID>
    public let waitingCommands: Int
    public let conflicts: [NativeSyncConflict]
    public let lastSync: Date?
    public let damaged: Int
    public let devices: [NativeSyncDevice]
    public let deviceID: UUID?
    public let authors: [UUID: String]

    public static let off = Self(
        enabled: false, waitingEvents: [], waitingCommands: 0, conflicts: [], lastSync: nil, damaged: 0)

    public init(
        enabled: Bool, waitingEvents: Set<UUID>, waitingCommands: Int, conflicts: [NativeSyncConflict],
        lastSync: Date?, damaged: Int, devices: [NativeSyncDevice] = [], deviceID: UUID? = nil,
        authors: [UUID: String] = [:]
    ) {
        self.devices = devices
        self.deviceID = deviceID
        self.authors = authors
        self.enabled = enabled
        self.waitingEvents = waitingEvents
        self.waitingCommands = waitingCommands
        self.conflicts = conflicts
        self.lastSync = lastSync
        self.damaged = damaged
    }
}

public protocol NativeSyncTransport: Sendable {
    func accountAvailable() async throws -> Bool
    func accountIdentity() async throws -> String?
    func keyRecord(spaceID: SpaceID) async throws -> NativeSyncKeyRecord?
    func createKeyRecord(_ record: NativeSyncKeyRecord, spaceID: SpaceID) async throws
    func upload(_ envelopes: [NativeSyncEnvelope], spaceID: SpaceID) async throws -> Set<UUID>
    func fetch(spaceID: SpaceID, after token: Data?) async throws -> (envelopes: [NativeSyncEnvelope], token: Data?)
    func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) async throws
    func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool) async throws
        -> Bool
}

public enum NativeRecordAuthor {
    public static func deviceID(of event: EntityID<LedgerEvent>, in book: LedgerBook) -> UUID? {
        book.journal.first { record in
            guard case .committed(let references) = record.result.outcome else { return false }
            return references.contains { reference in
                if case .event(let scoped) = reference { return scoped.id == event }
                return false
            }
        }?.command.authorDeviceID
    }
}
