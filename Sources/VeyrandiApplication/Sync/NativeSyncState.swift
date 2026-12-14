public import Foundation

public struct NativeSyncDevice: Hashable, Sendable, Identifiable, Codable {
    public let syncID: NativeSyncID
    public let publicKey: Data
    public let author: UUID
    public let name: String
    public let lastSync: Date
    public let entered: Date?
    public let account: String
    public let participant: String?
    public var owner: String?
    public var listed: Bool
    public var firstRead: Date
    public var recordDeleted: Bool

    public var id: UUID { syncID.recordID }

    public init(
        publicKey: Data, author: UUID, name: String, lastSync: Date, entered: Date? = nil,
        account: String, participant: String? = nil, owner: String? = nil, listed: Bool = true,
        firstRead: Date? = nil, recordDeleted: Bool = false
    ) {
        syncID = NativeSyncID(publicKey: publicKey)
        self.publicKey = publicKey
        self.author = author
        self.name = name
        self.lastSync = lastSync
        self.entered = entered
        self.account = account
        self.participant = participant
        self.owner = owner
        self.listed = listed
        self.firstRead = firstRead ?? lastSync
        self.recordDeleted = recordDeleted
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
    public func holder(of author: UUID) -> String? {
        let claims = devices.filter { $0.author == author }
        guard let earliest = claims.map(\.firstRead).min() else { return nil }
        let owners = Set(claims.filter { $0.firstRead == earliest }.map(\.owner))
        guard owners.count == 1, let owner = owners.first else { return nil }
        return owner
    }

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
    public var awaiting: [NativeSyncDevice]
    public var contested: Set<UUID>
    public var keyWaits: [Int: Int]
    public var salt: Data?
    public var notices: Set<NativeSyncNotice>
    public var zoneOffset: Int

    public init(
        uploaded: Set<UUID> = [], received: Set<UUID> = [], unreadable: Set<UUID> = [], token: Data? = nil,
        held: [NativeSyncCommand] = [], conflicts: [NativeSyncConflict] = [], dismissed: Set<UUID> = [],
        lastSync: Date? = nil, deviceID: UUID = UUID(), devices: [NativeSyncDevice] = [],
        awaiting: [NativeSyncDevice] = [],
        contested: Set<UUID> = [], keyWaits: [Int: Int] = [:], salt: Data? = nil,
        notices: Set<NativeSyncNotice> = [], zoneOffset: Int = 0
    ) {
        self.salt = salt
        self.notices = notices
        self.zoneOffset = zoneOffset
        self.keyWaits = keyWaits
        self.awaiting = awaiting
        self.contested = contested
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

public enum NativeSyncNotice: String, Hashable, Sendable, Codable {
    case leftKeyRecord, refusedKeyRecord, zoneKeyRecordMissing, otherZoneKeyRecord, otherCopy, keyRecordNotWritten
    case manyCopies, listFull, manyDevices
}

public struct NativeCloudCopyTarget: Codable, Hashable, Sendable {
    public let account: String
    public let generation: String
    public init(account: String, generation: String) { self.account = account; self.generation = generation }
}

public struct NativeSyncStatus: Hashable, Sendable {
    public let enabled: Bool
    public let waitingEvents: Set<UUID>
    public let waitingCommands: Int
    public let conflicts: [NativeSyncConflict]
    public let lastSync: Date?
    public let damaged: Int
    public let contested: Int
    public let devices: [NativeSyncDevice]
    public let deviceID: UUID?
    public let authors: [UUID: String]
    public let notices: Set<NativeSyncNotice>

    public static let off = Self(
        enabled: false, waitingEvents: [], waitingCommands: 0, conflicts: [], lastSync: nil, damaged: 0)

    public init(
        enabled: Bool, waitingEvents: Set<UUID>, waitingCommands: Int, conflicts: [NativeSyncConflict],
        lastSync: Date?, damaged: Int, contested: Int = 0, devices: [NativeSyncDevice] = [], deviceID: UUID? = nil,
        authors: [UUID: String] = [:], notices: Set<NativeSyncNotice> = []
    ) {
        self.notices = notices
        self.devices = devices
        self.deviceID = deviceID
        self.authors = authors
        self.enabled = enabled
        self.waitingEvents = waitingEvents
        self.waitingCommands = waitingCommands
        self.conflicts = conflicts
        self.lastSync = lastSync
        self.damaged = damaged
        self.contested = contested
    }

    public var ownParticipant: String? {
        devices.first { $0.id == deviceID }.flatMap { authors[$0.author] }
    }
}

extension NativeSyncState {
    public func restarted(salt: Data?) -> NativeSyncState {
        var state = NativeSyncState(deviceID: deviceID, salt: salt)
        state.held = held
        state.conflicts = conflicts
        state.dismissed = dismissed
        state.received = received
        return state
    }
}

extension NativeSyncState {
    var unconfirmedDevices: [NativeSyncDevice] {
        return awaiting.filter { awaited in
            !devices.contains { $0.id == awaited.id && $0.entered != nil && !$0.recordDeleted }
        }
    }
}
