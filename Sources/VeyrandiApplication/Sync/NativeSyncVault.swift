import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeSyncLastCopy: Hashable, Sendable, Codable {
    public internal(set) var account: String
    public let salt: Data
    public let sealed: Data
    public let parents: [NativeSyncParentProof]
    public let entered: Date
    public let parentKey: NativeSyncParentKey
    public internal(set) var carried: [NativeSyncParentKey]
    public let sealedCarried: Data

    public init(
        account: String, salt: Data, sealed: Data, parents: [NativeSyncParentProof] = [], entered: Date,
        parentKey: NativeSyncParentKey, carried: [NativeSyncParentKey] = [], sealedCarried: Data = Data()
    ) {
        self.account = account
        self.salt = salt
        self.sealed = sealed
        self.parents = parents
        self.entered = entered
        self.parentKey = parentKey
        self.carried = carried
        self.sealedCarried = sealedCarried
    }

    var target: NativeCloudCopyTarget { .init(account: account, generation: zoneRecord.generation) }

    public var zoneRecord: NativeSyncZoneKeyRecord {
        .init(salt: salt, sealed: sealed, parents: parents, carried: sealedCarried)
    }
}

public struct NativeSyncTurnOnMark: Hashable, Sendable, Codable {
    public let salt: Data
    public let sealedHash: Data

    public init(_ record: NativeSyncKeyRecord) {
        salt = record.salt
        sealedHash = Data(SHA256.hash(data: record.sealed))
    }

    public func marks(_ record: NativeSyncKeyRecord?) -> Bool {
        guard let record else { return false }
        return record.salt == salt && Data(SHA256.hash(data: record.sealed)) == sealedHash
    }
}

public struct NativeSyncLeftCopy: Hashable, Sendable, Codable {
    public let salt: Data
    public let sealedHash: Data
    public var parentKey: NativeSyncParentKey?
}

public struct NativeSyncFirstRead: Hashable, Sendable, Codable {
    public let syncID: NativeSyncID
    public let date: Date
}

public struct NativeSyncRefusedZone: Hashable, Sendable, Codable {
    public let zone: String
    public let recordHash: Data
    public let grantHash: Data?

    public init(zone: String, recordHash: Data, grantHash: Data?) {
        self.zone = zone
        self.recordHash = recordHash
        self.grantHash = grantHash
    }
}

public struct NativeSyncStop: Hashable, Sendable, Codable {
    public enum Reason: String, Hashable, Sendable, Codable {
        case otherKeyRecord, preparing, retired, undecodable, noKeyRecord, zoneMissing, laterGrant
    }

    public let reason: Reason
    public let storedAt: Date

    public init(reason: Reason, storedAt: Date) {
        self.reason = reason
        self.storedAt = storedAt
    }
}

public struct NativeSyncVault: Hashable, Sendable, Codable {
    public static let format = "veyrandi-sync-item-2"
    public static let listLimit = 200

    public private(set) var format = Self.format
    public private(set) var counter: UInt64 = 0
    private let space: UUID
    private var bookKey: Data?
    private var kitCode: Data?
    private var epochs: [Int: Data] = [:]
    private var memberSeed: Data?
    public private(set) var shareOwnerKey: Data?
    public private(set) var shareInvitation: UUID?
    public private(set) var lastCopy: NativeSyncLastCopy?
    public private(set) var leftCopies: [NativeSyncLeftCopy] = []
    public private(set) var otherCopies: [Data] = []
    public private(set) var kitMarks: [Data] = []
    public private(set) var firstReads: [NativeSyncFirstRead] = []
    public private(set) var lostCopy = false
    public private(set) var refusedZones: [NativeSyncRefusedZone] = []
    public private(set) var refusedRecords: [Data] = []
    public private(set) var refusedDamaged = false
    public private(set) var stop: NativeSyncStop?
    public private(set) var stops = 0
    public private(set) var wrongCodes = 0
    public private(set) var turnOn: NativeSyncTurnOnMark?

    public init(spaceID: SpaceID) { space = spaceID.rawValue }

    public var spaceID: SpaceID { SpaceID(space) }

    public var listFull: Bool {
        [leftCopies.count, otherCopies.count, kitMarks.count].contains { $0 >= Self.listLimit }
    }

    public func key() throws -> NativeSyncKey? { try bookKey.map(NativeSyncKey.init(bytes:)) }

    public func kit() throws -> NativeSyncRecoveryKit? {
        try kitCode.map { try NativeSyncRecoveryKit(spaceID: spaceID, code: $0) }
    }

    public func memberKey() throws -> NativeSyncMemberKey? { try memberSeed.map(NativeSyncMemberKey.init(seed:)) }

    public func epochKeys() throws -> [Int: NativeSyncKey] { try epochs.mapValues(NativeSyncKey.init(bytes:)) }

    public var parentKeys: [NativeSyncParentKey] {
        (lastCopy.map { [$0.parentKey] } ?? []) + leftCopies.compactMap(\.parentKey) + (lastCopy?.carried ?? [])
    }

    public func held(kitMark: Data) -> Bool { kitMarks.contains(kitMark) }

    public mutating func markKit(_ kitMark: Data) -> Bool {
        if kitMarks.contains(kitMark) { return true }
        guard kitMarks.count < Self.listLimit else { return false }
        kitMarks.append(kitMark)
        return true
    }

    @discardableResult
    public mutating func enter(
        _ copy: NativeSyncLastCopy, key: NativeSyncKey, kit: NativeSyncRecoveryKit, kitMark: Data,
        turnOn record: NativeSyncKeyRecord? = nil
    ) -> Bool {
        var complete = true
        if lastCopy?.salt != copy.salt {
            leftCopies.removeAll { $0.salt == copy.salt }
            if let last = lastCopy {
                leftCopies.removeAll { $0.salt == last.salt }
                if leftCopies.count < Self.listLimit {
                    leftCopies.insert(
                        .init(
                            salt: last.salt, sealedHash: Data(SHA256.hash(data: last.sealed)),
                            parentKey: last.parentKey),
                        at: 0)
                } else {
                    complete = false
                }
            }
            lastCopy = copy
            stops = 0
        } else {
            lastCopy?.account = copy.account
        }
        bookKey = key.bytes
        kitCode = kit.code
        epochs = [:]
        if !kitMarks.contains(kitMark) {
            if kitMarks.count < Self.listLimit { kitMarks.append(kitMark) } else { complete = false }
        }
        stop = nil
        lostCopy = false
        wrongCodes = 0
        turnOn = record.map(NativeSyncTurnOnMark.init)
        boundParentKeys()
        return complete
    }

    public func isOlder(than other: Self) -> Bool { counter < other.counter }

    public func written(over current: Self?) throws -> Self {
        guard counter == current?.counter ?? 0 else { throw NativeSyncError.operationConflict }
        var next = self
        next.counter = (current?.counter ?? 0) + 1
        return next
    }

    public mutating func follow(_ current: Self?) { counter = current?.counter ?? 0 }

    public var earlierCopySalts: Set<Data> {
        Set(leftCopies.map(\.salt) + otherCopies).subtracting([lastCopy?.salt].compactMap(\.self))
    }

    public func hasLeftCopy(salt: Data) -> Bool { leftCopies.contains { $0.salt == salt } }

    public static func parentList(
        of vault: Self?, others: [NativeSyncParentKey], carriedOfOthers: [NativeSyncParentKey]
    ) -> [NativeSyncParentKey] {
        NativeSyncParentKey.parentList(
            others: others, last: vault?.lastCopy?.parentKey, left: vault?.leftCopies.compactMap(\.parentKey) ?? [],
            carriedOfLast: vault?.lastCopy?.carried ?? [], carriedOfOthers: carriedOfOthers)
    }

    public var turningOn: Bool { turnOn != nil }

    public func marksTurnOn(_ record: NativeSyncKeyRecord?) -> Bool { turnOn?.marks(record) == true }

    public mutating func endTurnOn() { turnOn = nil }

    public mutating func storeStop(_ reason: NativeSyncStop.Reason, at date: Date) {
        stop = .init(reason: reason, storedAt: date)
        stops += 1
    }

    public mutating func answerNo(damaged: Bool, refusing zones: [NativeSyncRefusedZone]) {
        if damaged { refusedDamaged = true }
        for zone in zones { refuse(zone: zone) }
        stop = nil
    }

    public mutating func noteAccountRecordRead() { refusedDamaged = false }

    public mutating func noteCopyLost() { lostCopy = true }

    public mutating func noteCopyFound() { lostCopy = false }

    public mutating func countWrongCode() { wrongCodes += 1 }

    public mutating func addOtherCopy(_ salt: Data) -> Bool {
        guard !otherCopies.contains(salt) else { return true }
        guard otherCopies.count < Self.listLimit else { return false }
        otherCopies.append(salt)
        return true
    }

    public mutating func enterShared(
        _ keys: [Int: NativeSyncKey], from link: NativeSharingInvitationLink, member: NativeSyncMemberKey
    ) {
        bookKey = keys[1]?.bytes
        kitCode = link.secret.code
        epochs = keys.filter { $0.key > 1 }.mapValues(\.bytes)
        memberSeed = member.seed
        shareOwnerKey = link.ownerKey
        shareInvitation = link.invitationID
    }

    public mutating func takeShared(_ keys: [Int: NativeSyncKey], confirmed: Bool) -> Bool {
        let before = (bookKey, kitCode, epochs)
        if let base = keys[1] { bookKey = base.bytes }
        if confirmed { kitCode = nil }
        epochs.merge(keys.filter { $0.key > 1 }.mapValues(\.bytes)) { $1 }
        return before != (bookKey, kitCode, epochs)
    }

    public mutating func setEpochKey(_ key: NativeSyncKey, epoch: Int) throws {
        guard bookKey != nil else { throw NativeSyncError.missingKey }
        epochs[epoch] = key.bytes
    }

    public mutating func turnSyncOff() {
        bookKey = nil
        kitCode = nil
        epochs = [:]
        memberSeed = nil
        shareOwnerKey = nil
        shareInvitation = nil
    }

    public mutating func refuse(zone: NativeSyncRefusedZone) {
        refusedZones.removeAll { $0.zone == zone.zone }
        refusedZones = Array((refusedZones + [zone]).suffix(Self.listLimit))
    }

    public func isRefused(_ zone: NativeSyncZoneKeyRecord, grant: NativeSyncGrant?) -> Bool {
        refusedZones.contains { $0 == .init(zone: zone.generation, recordHash: zone.digest, grantHash: grant?.digest) }
    }

    public func isRefused(_ record: NativeSyncKeyRecord) -> Bool { refusedRecords.contains(record.digest) }

    public mutating func refuse(recordHash: Data) {
        guard !refusedRecords.contains(recordHash) else { return }
        refusedRecords = Array((refusedRecords + [recordHash]).suffix(Self.listLimit))
    }

    public func firstRead(of syncID: NativeSyncID) -> Date? { firstReads.first { $0.syncID == syncID }?.date }

    public mutating func noteFirstRead(of syncID: NativeSyncID, at date: Date, keeping kept: Set<NativeSyncID>)
        -> Bool
    {
        guard firstRead(of: syncID) == nil else { return true }
        if firstReads.count >= Self.listLimit {
            guard let index = firstReads.firstIndex(where: { !kept.contains($0.syncID) }) else { return false }
            firstReads.remove(at: index)
        }
        firstReads.append(.init(syncID: syncID, date: date))
        return true
    }

    private mutating func boundParentKeys() {
        var room = NativeSyncParentKey.limit - (lastCopy == nil ? 0 : 1)
        for index in leftCopies.indices where leftCopies[index].parentKey != nil {
            if room > 0 { room -= 1 } else { leftCopies[index].parentKey = nil }
        }
        if var copy = lastCopy {
            copy.carried = Array(copy.carried.prefix(room))
            lastCopy = copy
        }
    }
}

extension NativeSyncVault: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "<redacted sync item>" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["space": spaceID, "counter": counter]) }
}
