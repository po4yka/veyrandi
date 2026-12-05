import CryptoKit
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
    case storageFull
    case transport
    case keyReplaced
    case keyRecordChanged
    case removalNotDone
    case removalNotComplete
    case stopStored
    case heldKit
    case wrongKitCode
    case wholeKitNeeded
    case twoCopies
    case copyNotOpen
    case notContinued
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
    public static let zoneFormat = "veyrandi-sync-zone-key-1"
    public var generation: String { salt.map { String(format: "%02x", $0) }.joined() }
    public var digest: Data { Data(SHA256.hash(data: salt + sealed)) }
    public let salt: Data
    public let sealed: Data
    public init(salt: Data, sealed: Data) {
        self.salt = salt
        self.sealed = sealed
    }
}

public enum NativeSyncPhase: String, Hashable, Sendable, Codable { case preparing, active, retired }

public struct NativeSyncAccountRecord: Hashable, Sendable {
    public let key: NativeSyncKeyRecord?
    public let phase: NativeSyncPhase
    public let version: Data

    public init(key: NativeSyncKeyRecord?, phase: NativeSyncPhase, version: Data) {
        self.key = key
        self.phase = phase
        self.version = version
    }

    public var activeKey: NativeSyncKeyRecord? { phase == .active ? key : nil }
}

public struct NativeSyncZoneKeyRecord: Hashable, Sendable, Codable {
    public let salt: Data
    public let sealed: Data
    public let parents: [NativeSyncParentProof]
    public let carried: Data

    public init(salt: Data, sealed: Data, parents: [NativeSyncParentProof], carried: Data) {
        self.salt = salt
        self.sealed = sealed
        self.parents = parents
        self.carried = carried
    }

    public var generation: String { salt.map { String(format: "%02x", $0) }.joined() }

    public var digest: Data {
        Data(SHA256.hash(data: salt + sealed + parents.reduce(Data()) { $0 + $1.salt + $1.proof } + carried))
    }
}

public enum NativeSyncZoneRead: Hashable, Sendable {
    case noZone
    case noRecord
    case record(NativeSyncZoneKeyRecord)

    public var record: NativeSyncZoneKeyRecord? {
        if case .record(let value) = self { value } else { nil }
    }
}

public struct NativeSyncUpload: Hashable, Sendable {
    public let written: Set<UUID>
    public let changed: Set<UUID>

    public init(written: Set<UUID>, changed: Set<UUID> = []) {
        self.written = written
        self.changed = changed
    }
}

public struct NativeSyncStored: Hashable, Sendable {
    public let envelope: NativeSyncEnvelope?
    public let version: Data

    public init(envelope: NativeSyncEnvelope?, version: Data) {
        self.envelope = envelope
        self.version = version
    }
}

public struct NativeSyncHeader: Hashable, Sendable {
    public static let format = "veyrandi-sync-command-2"
    public static let deviceFormat = "veyrandi-sync-device-2"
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
