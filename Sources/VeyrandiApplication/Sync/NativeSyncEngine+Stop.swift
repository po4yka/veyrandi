public import Foundation
import VeyrandiCore

public struct NativeSyncQuestion: Hashable, Sendable {
    public let reason: NativeSyncStop.Reason
    public let entered: Date?
    public let stops: Int

    public var laterGrant: Bool { reason == .laterGrant }
}

enum NativeSyncAccountCheck {
    case own
    case notice(NativeSyncNotice)
    case stop(NativeSyncStop.Reason)
}

struct NativeSyncZoneScan {
    var later: [NativeSyncRefusedZone] = []
    var others: [NativeSyncOtherCopy] = []
    var many = false
    var next = 0
}

extension NativeSyncEngine {
    static let zoneReadLimit = 400

    public func question() async throws -> NativeSyncQuestion? {
        guard let vault = try await services.keys.vault(spaceID: spaceID), let stop = vault.stop else { return nil }
        return .init(reason: stop.reason, entered: vault.lastCopy?.entered, stops: vault.stops)
    }

    public func answerNo() async throws { try await queue.run { try await self.answeredNo() } }

    public func writeKeyRecords() async throws { try await queue.run { try await self.wroteKeyRecords() } }

    public func otherCopies() async throws -> [NativeSyncOtherCopy] {
        try await queue.run {
            guard let vault = try await self.services.keys.vault(spaceID: self.spaceID) else { return [] }
            return try await self.scannedZones(vault: vault, offset: 0, limit: nil).others
        }
    }

    public func refuseOtherCopy(_ copy: NativeSyncOtherCopy) async throws {
        try await queue.run {
            guard var vault = try await self.services.keys.vault(spaceID: self.spaceID),
                case .record(let zone) = try await self.services.transport.zoneKeyRecord(
                    salt: copy.salt, spaceID: self.spaceID)
            else { return }
            let grant = try await self.ownGrant(salt: copy.salt)
            vault.refuse(zone: .init(zone: zone.generation, recordHash: zone.digest, grantHash: grant?.digest))
            try await self.services.keys.write(vault)
        }
    }

    func checkedCopy(_ current: NativeSyncState) async throws -> NativeSyncState {
        var state = current
        guard try await services.keys.key(spaceID: spaceID) != nil else { throw NativeSyncError.missingKey }
        if try await services.access?.isMember(spaceID: spaceID) == true { return state }
        guard let vault = try await services.keys.vault(spaceID: spaceID), let copy = vault.lastCopy else {
            throw NativeSyncError.missingKey
        }
        var notices: Set<NativeSyncNotice> = []
        if let notice = try await checkedZone(copy, vault: vault) { notices.insert(notice) }
        if let notice = try await checkedAccount(vault) { notices.insert(notice) }
        if vault.lostCopy, var fresh = try await services.keys.vault(spaceID: spaceID) {
            fresh.lostCopy = false
            try await services.keys.write(fresh)
        }
        let scan = try await scannedZones(vault: vault, offset: state.zoneOffset, limit: Self.zoneReadLimit)
        guard scan.later.isEmpty else {
            try await storeStop(.laterGrant)
            throw NativeSyncError.stopStored
        }
        if !scan.others.isEmpty { notices.insert(.otherCopy) }
        if scan.many { notices.insert(.manyCopies) }
        if state.notices.contains(.keyRecordNotWritten), notices.contains(.refusedKeyRecord) {
            notices.insert(.keyRecordNotWritten)
        }
        state.notices = notices
        state.zoneOffset = scan.next
        return state
    }

    private func checkedAccount(_ vault: NativeSyncVault) async throws -> NativeSyncNotice? {
        let read: NativeSyncAccountRecord?
        do {
            read = try await services.transport.accountKeyRecord(spaceID: spaceID)
        } catch NativeSyncError.damaged {
            if vault.refusedDamaged { return .refusedKeyRecord }
            try await storeStop(.undecodable)
            throw NativeSyncError.stopStored
        }
        if vault.refusedDamaged, var fresh = try await services.keys.vault(spaceID: spaceID) {
            fresh.refusedDamaged = false
            try await services.keys.write(fresh)
        }
        switch try accountRecordState(read, vault: vault) {
        case .stop(let reason):
            try await storeStop(reason)
            throw NativeSyncError.stopStored
        case .notice(let notice): return notice
        case .own: return nil
        }
    }

    private func checkedZone(
        _ copy: NativeSyncLastCopy, vault: NativeSyncVault
    ) async throws -> NativeSyncNotice? {
        switch try await zoneRead(salt: copy.salt) {
        case .noZone:
            if vault.lostCopy { throw NativeSyncError.cloudCopyRemoved }
            try await storeStop(.zoneMissing)
            throw NativeSyncError.stopStored
        case .noRecord: return .zoneKeyRecordMissing
        case .record(let zone): return zone == copy.zoneRecord ? nil : .otherZoneKeyRecord
        case nil: return .otherZoneKeyRecord
        }
    }

    private func accountRecordState(
        _ read: NativeSyncAccountRecord?, vault: NativeSyncVault
    ) throws -> NativeSyncAccountCheck {
        guard let read else { return .stop(.noKeyRecord) }
        if let record = read.key, vault.isRefused(record) { return .notice(.refusedKeyRecord) }
        switch read.phase {
        case .preparing: return vault.turnOn?.marks(read.key) == true ? .own : .stop(.preparing)
        case .retired: return .stop(.retired)
        case .active: break
        }
        guard let record = read.key else { return .stop(.undecodable) }
        if try isOwn(record, vault: vault) { return .own }
        if vault.leftCopies.contains(where: { $0.salt == record.salt }) { return .notice(.leftKeyRecord) }
        return .stop(.otherKeyRecord)
    }

    private func isOwn(_ record: NativeSyncKeyRecord, vault: NativeSyncVault) throws -> Bool {
        guard record.salt == vault.lastCopy?.salt, let kit = try vault.kit(), let key = try vault.key() else {
            return false
        }
        return opens(record, kit: kit, to: key)
    }

    func scannedZones(vault: NativeSyncVault, offset: Int, limit: Int?) async throws -> NativeSyncZoneScan {
        var scan = NativeSyncZoneScan()
        guard let copy = vault.lastCopy, let grantKey = try await services.keys.grantKey(spaceID: spaceID) else {
            return scan
        }
        let salts = try await services.transport.zoneSalts(spaceID: spaceID).filter { $0 != copy.salt }
            .sorted { $0.lexicographicallyPrecedes($1) }
        let count = limit ?? salts.count
        scan.many = salts.count > count
        let start = scan.many ? offset % salts.count : 0
        scan.next = scan.many ? (start + count) % salts.count : 0
        for salt in Array(salts[start...] + salts[..<start]).prefix(count) {
            guard case .record(let zone) = try await zoneRead(salt: salt) else { continue }
            let grant = try await grantRead(grantKey.syncID, salt: salt)
            guard !vault.isRefused(zone, grant: grant),
                let candidate = try await grantedCandidate(salt: salt, grantKey: grantKey, vault: vault)
            else { continue }
            if continues(candidate, vault: vault) {
                scan.later.append(.init(zone: zone.generation, recordHash: zone.digest, grantHash: grant?.digest))
            } else if !copy.parents.contains(where: { $0.salt == salt }),
                !vault.leftCopies.contains(where: { $0.salt == salt })
            {
                scan.others.append(try otherCopy(candidate))
            }
        }
        return scan
    }

    private func answeredNo() async throws {
        guard var vault = try await services.keys.vault(spaceID: spaceID), vault.stop != nil,
            let copy = vault.lastCopy
        else { return }
        let (read, damaged) = try await readForAnswer()
        if let record = read?.key { vault.refuse(recordHash: record.digest) }
        if damaged { vault.refusedDamaged = true }
        for zone in try await scannedZones(vault: vault, offset: 0, limit: nil).later { vault.refuse(zone: zone) }
        vault.stop = nil
        let state = try await services.state.read(spaceID: spaceID)
        guard let kit = try vault.kit(), let key = try vault.key(), let state else {
            return try await services.keys.write(vault)
        }
        switch try await zoneRead(salt: copy.salt) {
        case .noZone:
            vault.lostCopy = true
            return try await services.keys.write(vault)
        case .noRecord: try await services.transport.writeZoneKeyRecord(copy.zoneRecord, spaceID: spaceID)
        case .record, nil: break
        }
        try await services.keys.write(vault)
        var restarted = restartedState(salt: copy.salt, from: state)
        do {
            try await services.transport.saveAccountKeyRecord(
                try services.crypto.seal(key, epoch: 1, salt: copy.salt, with: kit), phase: .active, over: read,
                spaceID: spaceID)
        } catch NativeSyncError.keyRecordChanged {
            restarted.notices = [.keyRecordNotWritten]
        }
        try await services.state.save(restarted, spaceID: spaceID)
    }

    private func readForAnswer() async throws -> (NativeSyncAccountRecord?, damaged: Bool) {
        do {
            return (try await services.transport.accountKeyRecord(spaceID: spaceID), false)
        } catch NativeSyncError.damaged {
            return (nil, true)
        }
    }

    private func wroteKeyRecords() async throws {
        guard let vault = try await services.keys.vault(spaceID: spaceID), vault.stop == nil,
            let copy = vault.lastCopy, let kit = try vault.kit(), let key = try vault.key()
        else { throw NativeSyncError.stopStored }
        switch try await zoneRead(salt: copy.salt) {
        case .noZone: throw NativeSyncError.cloudCopyRemoved
        case .noRecord: try await services.transport.writeZoneKeyRecord(copy.zoneRecord, spaceID: spaceID)
        case .record, nil: break
        }
        for _ in 1...Self.keySaveLimit {
            let read = try await services.transport.accountKeyRecord(spaceID: spaceID)
            if let record = read?.activeKey, try isOwn(record, vault: vault) { return }
            do {
                try await services.transport.saveAccountKeyRecord(
                    try services.crypto.seal(key, epoch: 1, salt: copy.salt, with: kit), phase: .active,
                    over: read, spaceID: spaceID)
                return
            } catch NativeSyncError.keyRecordChanged {
                continue
            }
        }
        throw NativeSyncError.keyRecordChanged
    }

    private func ownGrant(salt: Data) async throws -> NativeSyncGrant? {
        guard let grantKey = try await services.keys.grantKey(spaceID: spaceID) else { return nil }
        return try await grantRead(grantKey.syncID, salt: salt)
    }
}
