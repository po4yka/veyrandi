public import Foundation

public struct NativeSyncPendingRemoval: Hashable, Sendable, Codable {
    public static let format = "veyrandi-sync-pending-removal-5"

    public struct Made: Hashable, Sendable, Codable {
        let key: Data
        let kit: Data
        let sourceKeys: [Int: Data]
        let ownerAccount: String
        public let account: NativeSyncKeyRecord
        public let zone: NativeSyncZoneKeyRecord
        public let removed: [NativeSyncID]
        public let granted: [NativeSyncDevice]
        public let remaining: [NativeSyncDevice]
    }

    public struct Joined: Hashable, Sendable, Codable {
        public let salt: Data
        let parentKey: NativeSyncParentKey
        let carried: [NativeSyncParentKey]
        let kitMark: Data
    }

    public private(set) var format = Self.format
    public let oldSalt: Data
    public let listed: [NativeSyncDevice]
    public let unopened: Int
    public let fromStop: Bool
    public let joined: [Joined]
    public let notInOther: Set<UUID>
    public let newHere: Set<UUID>
    public var made: Made?
    public var confirmed = false
    public var stepSixStarted = false
    var stopAfterRemoval = false
    public var uploaded: Set<UUID> = []

    public init(
        oldSalt: Data, listed: [NativeSyncDevice], unopened: Int, fromStop: Bool, joined: [Joined] = [],
        notInOther: Set<UUID> = [], newHere: Set<UUID> = []
    ) {
        self.oldSalt = oldSalt
        self.listed = listed
        self.unopened = unopened
        self.fromStop = fromStop
        self.joined = joined
        self.notInOther = notInOther
        self.newHere = newHere
    }

    var list: NativeSyncRemovalList {
        .init(devices: listed, unopened: unopened, fromStop: fromStop, notInOther: notInOther, newHere: newHere)
    }

    public var newSalt: Data? { made?.account.salt }
}

extension NativeSyncPendingRemoval: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "<redacted pending removal>" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["stepSixStarted": stepSixStarted]) }
}

public struct NativeSyncRemovalList: Hashable, Sendable {
    public let devices: [NativeSyncDevice]
    public let unopened: Int
    public let fromStop: Bool
    public let notInOther: Set<UUID>
    public let newHere: Set<UUID>

    public var selected: Set<UUID> { notInOther.union(newHere) }
}

public struct NativeSyncRemovalKit: Sendable {
    public let kit: NativeSyncRecoveryKit
    public let kitCode: NativeSyncKitCode
}

public struct NativeSyncRemovalResult: Sendable {
    public let kitCode: NativeSyncKitCode
    public let signalWritten: Bool
    public let unconfirmed: [NativeSyncDevice]
}

public struct NativeSyncKitCodes: Sendable {
    public let kitCode: NativeSyncKitCode
    public let copyCheck: NativeSyncCopyCheck
}
