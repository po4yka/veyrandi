public import Foundation
public import VeyrandiCore

public enum NativeSyncError: Error, Equatable, Sendable {
    /// No iCloud account, or iCloud is restricted on this device.
    case accountUnavailable
    /// iCloud already holds a key for this book; this device must join with the recovery kit.
    case alreadyEnabled
    /// iCloud has no key for this book, so there is nothing to join.
    case notEnabled
    case wrongRecoveryKit
    /// The recovery kit names another book than the one that is open.
    case otherBook
    /// A record failed authentication, has an unknown format, or is too large.
    case damaged
    /// Sync is on, but this device has no key for the book.
    case missingKey
    /// The book of the kit is already on this device as another local book.
    case bookOnThisDevice
    /// The book holds records that its command history cannot rebuild, for example a restored archive.
    case notRebuildable
    /// The signed-in iCloud account has no zone for a book that was syncing. The records on this device stay.
    case cloudCopyRemoved
    /// The owner removed this person from a shared book, or this person left it.
    case accessEnded
    /// Another device of the person removed this device from sync.
    case deviceRemoved
    /// The iCloud storage of the person is full. Changes wait on this device.
    case storageFull
    case transport
    /// iCloud holds this book under another key: the copy was deleted and sync was turned on again on another
    /// device. This device uploads nothing until it joins again with the new recovery kit.
    case keyReplaced
}

/// The 256-bit secret of one book. It never leaves the device in plaintext.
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

/// The user-held secret that lets another device of the same person read the book. It names the book and holds
/// 256 random bits, so it needs no password stretching. The cloud never stores it.
public struct NativeSyncRecoveryKit: Hashable, Sendable {
    public static let prefix = "VEYRANDI-SYNC-1"
    public let spaceID: SpaceID
    public let code: Data

    public init(spaceID: SpaceID, code: Data) throws {
        guard code.count == 32 else { throw NativeSyncError.wrongRecoveryKit }
        self.spaceID = spaceID
        self.code = code
    }

    /// Accepts the text with any white space, as typed or pasted.
    public init(text: String) throws {
        let parts = text.filter { !$0.isWhitespace }.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0] == Self.prefix, let space = UUID(uuidString: String(parts[1])),
            let code = Data(base64Encoded: String(parts[2])), code.count == 32
        else { throw NativeSyncError.wrongRecoveryKit }
        self.spaceID = SpaceID(space)
        self.code = code
    }

    /// Read only to show or copy the kit after an explicit request.
    public var text: String { "\(Self.prefix):\(spaceID.rawValue.uuidString):\(code.base64EncodedString())" }
}

extension NativeSyncRecoveryKit: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "<redacted recovery kit>" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["kit": "<redacted>"]) }
}

/// The book key, sealed under a key derived from the recovery kit. This is the only key material in iCloud.
public struct NativeSyncKeyRecord: Hashable, Sendable, Codable {
    public let salt: Data
    public let sealed: Data
    public init(salt: Data, sealed: Data) {
        self.salt = salt
        self.sealed = sealed
    }
}

/// Authenticated, unencrypted header of one record. It binds the ciphertext to its book, object, and key epoch.
public struct NativeSyncHeader: Hashable, Sendable {
    public static let format = "veyrandi-sync-command-2"
    /// A device record: the name and the last sync of one device, encrypted like a command.
    public static let deviceFormat = "veyrandi-sync-device-1"
    /// A removal record: whether one device is removed. Only Remove device and Join write it, so the device record
    /// that each sync writes never undoes a removal.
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

    /// The additional authenticated data. A change to any header field fails authentication.
    public var authenticatedData: Data {
        Data("veyrandi-sync|\(spaceID.rawValue.uuidString)|\(objectID.uuidString)|\(epoch)|\(format)".utf8)
    }
}

/// One encrypted record as the transport stores it. The record name is the operation identity.
public struct NativeSyncEnvelope: Hashable, Sendable {
    public static let maximumSize = 700_000
    public let header: NativeSyncHeader
    public let sealed: Data
    /// The iCloud accounts that created the record and that last wrote it, as iCloud reports them on a fetch. They
    /// are not sealed, and no device can set them for another account; nil on upload.
    public let creator: String?
    public let writer: String?

    public init(header: NativeSyncHeader, sealed: Data, creator: String? = nil, writer: String? = nil) throws {
        guard sealed.count <= Self.maximumSize else { throw NativeSyncError.damaged }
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

    /// A record that the transport could not read. It has no body, so it never opens and is counted.
    public static func unreadable(header: NativeSyncHeader) -> Self { .init(unchecked: header) }
}

/// One accepted command in the transport form of the ledger adapter. The order key is the same on every device.
public struct NativeSyncCommand: Hashable, Sendable {
    public let operationID: UUID
    /// The place of the command in the fixed order. A device gives a new command the next number after the
    /// newest command that it has, so a command sorts after each command that its device knew, whatever the
    /// clocks of the devices say. The commit time orders only commands with one number, which no device knew of
    /// each other.
    public let order: UInt64
    public let committedAt: Date
    public let payload: Data

    /// No command has a larger order. A record with a larger one is not readable, so a next order always exists.
    public static let maximumOrder: UInt64 = 1 << 62

    /// A command is refused when its order is more than this above the newest accepted command before it in the
    /// fixed order. A device raises the order by one for each command, so only a forged order can jump; the
    /// allowance covers commands that are refused or not readable. The rule depends on the commands alone, so
    /// every device refuses the same commands, and a forged order cannot bring the order of a book near
    /// `maximumOrder`.
    public static let maximumOrderGap: UInt64 = 1 << 20

    public init(operationID: UUID, order: UInt64, committedAt: Date, payload: Data) {
        self.operationID = operationID
        self.order = order
        self.committedAt = committedAt
        self.payload = payload
    }

    /// Every device applies commands in this order, so every device reaches the same book.
    public static func precedes(_ lhs: Self, _ rhs: Self) -> Bool {
        (lhs.order, lhs.committedAt, lhs.operationID.uuidString)
            < (rhs.order, rhs.committedAt, rhs.operationID.uuidString)
    }
}

extension NativeSyncCommand: CustomDebugStringConvertible, CustomReflectable {
    public var debugDescription: String { "<sync command \(operationID.uuidString)>" }
    public var customMirror: Mirror { Mirror(self, children: ["operation": operationID]) }
}

/// A command that the fixed order could not apply. It stays visible until the person dismisses it.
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

/// Both versions of the records that a rejected command changes: the version in the book now, and the version that
/// the rejected command would give. A nil version means the record does not exist in that version.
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

/// The result of merging commands into the local book.
public struct NativeSyncMerge: Hashable, Sendable {
    /// Commands that the fixed order rejected, from this device and from others.
    public let rejected: [UUID]
    /// True when the book was rebuilt because a command arrived before local ones in the fixed order.
    public let replayed: Bool
    public init(rejected: [UUID], replayed: Bool) {
        self.rejected = rejected
        self.replayed = replayed
    }
}

/// The ledger side of sync. The adapter owns the command format; this boundary sees only opaque payloads.
public protocol NativeSyncLedger: Sendable {
    /// Every accepted command of the book, in journal order, with the events that it created or changed.
    func syncCommands(spaceID: SpaceID) async throws -> [(command: NativeSyncCommand, events: Set<UUID>)]
    /// Applies the commands that the book does not have yet in the fixed order, rebuilding the book when one sorts
    /// before a local command. `held` are earlier rejected commands that get another chance in a rebuild.
    func merge(_ incoming: [NativeSyncCommand], held: [NativeSyncCommand], spaceID: SpaceID) async throws
        -> NativeSyncMerge
    /// The identity of every accepted command and the events it created or changed, without encoding payloads.
    func journalEvents(spaceID: SpaceID) async throws -> [(operationID: UUID, events: Set<UUID>)]
    /// Throws `notRebuildable` when the command history cannot rebuild every record of the book.
    func requireRebuildable(spaceID: SpaceID) async throws
    /// The two versions of the records that the held command changes. Nothing is saved.
    func versions(of command: NativeSyncCommand, spaceID: SpaceID) async throws -> NativeSyncConflictVersions
    /// Applies the operations of the held command again on the current book as a new local command, so the rejected
    /// version wins on every device. Throws when the book refuses it, for example after a deletion.
    func reapply(_ command: NativeSyncCommand, spaceID: SpaceID, at instant: Date) async throws
}

/// Encryption of envelopes and of the book key. Implementations use authenticated encryption only.
public protocol NativeSyncCrypto: Sendable {
    func newKey() throws -> NativeSyncKey
    func newRecoveryKit(spaceID: SpaceID) throws -> NativeSyncRecoveryKit
    func seal(_ key: NativeSyncKey, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKeyRecord
    func open(_ record: NativeSyncKeyRecord, with kit: NativeSyncRecoveryKit) throws -> NativeSyncKey
    func seal(_ plaintext: Data, header: NativeSyncHeader, key: NativeSyncKey) throws -> NativeSyncEnvelope
    func open(_ envelope: NativeSyncEnvelope, key: NativeSyncKey) throws -> Data
}

/// The book key and its recovery kit on this device only. Neither syncs through iCloud Keychain.
public protocol NativeSyncKeyStore: Sendable {
    func key(spaceID: SpaceID) async throws -> NativeSyncKey?
    func kit(spaceID: SpaceID) async throws -> NativeSyncRecoveryKit?
    func save(_ key: NativeSyncKey, kit: NativeSyncRecoveryKit) async throws
    /// Book keys after a rotation. Epoch 1 is the key of `key(spaceID:)`.
    func epochKeys(spaceID: SpaceID) async throws -> [Int: NativeSyncKey]
    func saveEpochKey(_ key: NativeSyncKey, epoch: Int, spaceID: SpaceID) async throws
    func remove(spaceID: SpaceID) async throws
}

/// One device that syncs the book. The name is the model name that the device gives, such as iPhone or iPad.
/// The account is a digest of the iCloud account identity, so the list shows only the devices of this person, not
/// the devices of members of a shared book.
public struct NativeSyncDevice: Hashable, Sendable, Identifiable, Codable {
    public let id: UUID
    public let name: String
    public let lastSync: Date
    /// From the removal record of the device, not from its device record.
    public var removed: Bool
    public let account: String
    /// The share participant of the person on this device, in a shared book. It names the author of a record.
    public let participant: String?
    /// The iCloud account that created the device record, as iCloud reports it. Another account that writes over the
    /// record does not change it, and only this account can remove the device.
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

/// How this device appears in the zone. The ledger device ID is the author of each command of this device, so a
/// record can name the person who added it.
public struct NativeSyncDeviceIdentity: Sendable {
    public let id: UUID?
    public let name: String
    public let participant: @Sendable () async -> String?
    public init(
        id: UUID? = nil, name: String = "Device", participant: @escaping @Sendable () async -> String? = { nil }
    ) {
        self.id = id
        self.name = name
        self.participant = participant
    }
}

/// Local progress of one book: acknowledged uploads, the change token, and commands that the order rejected.
public struct NativeSyncState: Hashable, Sendable {
    public var uploaded: Set<UUID>
    /// Commands that came from iCloud; every other command of the book came from this device.
    public var received: Set<UUID>
    /// iCloud records that failed authentication or had an unknown format. They stay listed until a readable
    /// version of the same record arrives.
    public var unreadable: Set<UUID>
    public var token: Data?
    /// Every rejected command. Each device keeps them all, so every rebuild tries the same commands in the same
    /// order and every device keeps the same book. Dismissing a conflict only hides its message.
    public var held: [NativeSyncCommand]
    public var conflicts: [NativeSyncConflict]
    /// Conflicts that the person dismissed; their commands stay in `held`.
    public var dismissed: Set<UUID>
    public var lastSync: Date?
    /// The identity of this device in the zone of the book. It is new for each turn-on or join.
    public var deviceID: UUID
    /// The devices that announced themselves, this one included.
    public var devices: [NativeSyncDevice]
    /// True once this device cleared its removal record. The first sync of each turn-on or join clears it, before
    /// its first download, so a device that was removed earlier can come back.
    public var clearedRemoval: Bool
    /// For each key epoch that this device has no key for: the number of syncs that kept the change token for its
    /// records. At the limit the token moves on; when the key arrives, the device fetches from the start once.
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

/// Nil means sync is off for the book on this device.
public protocol NativeSyncStateStore: Sendable {
    func read(spaceID: SpaceID) async throws -> NativeSyncState?
    func save(_ state: NativeSyncState, spaceID: SpaceID) async throws
    func remove(spaceID: SpaceID) async throws
}

public struct NativeSyncStatus: Hashable, Sendable {
    public let enabled: Bool
    /// Events of local commands that iCloud has not acknowledged yet.
    public let waitingEvents: Set<UUID>
    public let waitingCommands: Int
    public let conflicts: [NativeSyncConflict]
    public let lastSync: Date?
    /// Records from iCloud that failed authentication or had an unknown format in the last sync.
    public let damaged: Int
    /// The devices that sync the book and were not removed, this one included.
    public let devices: [NativeSyncDevice]
    public let deviceID: UUID?
    /// The share participant of each device that ever synced the book, by ledger device ID.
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

/// The cloud store: one private zone per book that holds the key record and one envelope per command.
public protocol NativeSyncTransport: Sendable {
    func accountAvailable() async throws -> Bool
    /// A stable identity of the signed-in account, or nil when no account is available.
    func accountIdentity() async throws -> String?
    /// Nil when the book has no key record yet.
    func keyRecord(spaceID: SpaceID) async throws -> NativeSyncKeyRecord?
    /// Creates the zone and the key record. Throws `alreadyEnabled` when a key record exists.
    func createKeyRecord(_ record: NativeSyncKeyRecord, spaceID: SpaceID) async throws
    /// Saves envelopes and returns the object identities that the cloud acknowledged.
    func upload(_ envelopes: [NativeSyncEnvelope], spaceID: SpaceID) async throws -> Set<UUID>
    /// Changed envelopes after `token`, and the token to use next time.
    func fetch(spaceID: SpaceID, after token: Data?) async throws -> (envelopes: [NativeSyncEnvelope], token: Data?)
    /// Deletes the zone with its key and envelopes for all devices. A zone that is already gone counts as success.
    /// Throws `NativeSyncCopyFailure`.
    func deleteCloudCopy(spaceID: SpaceID) async throws
    /// True when iCloud holds the zone of the book.
    func holdsCloudCopy(spaceID: SpaceID) async throws -> Bool
}

/// The device that added a record: the author device of the command that first committed the record.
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
