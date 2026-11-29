public import Foundation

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
