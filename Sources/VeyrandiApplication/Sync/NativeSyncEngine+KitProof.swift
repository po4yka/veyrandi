public import Foundation
import VeyrandiCore

public enum NativeSyncKitProof: Sendable {
    case kit(NativeSyncRecoveryKit)
    case code(String)
}

public struct NativeSyncOtherCopy: Hashable, Sendable {
    public let salt: Data
    public let copyCheck: NativeSyncCopyCheck
    let kit: Data
}

public enum NativeSyncEntry: Hashable, Sendable {
    case entered
    case otherCopy(NativeSyncOtherCopy)
}

struct NativeSyncCandidate {
    let zone: NativeSyncZoneKeyRecord
    let key: NativeSyncKey
    let kit: NativeSyncRecoveryKit
}

struct NativeSyncKitZones {
    var found: [NativeSyncCandidate] = []
    var unopened = false
    var held = false
}

extension NativeSyncEngine {
    static let codeLimit = 20
    static let wrongCodeLimit = 10

    public func enterCopy(_ proof: NativeSyncKitProof) async throws -> NativeSyncEntry {
        try await queue.run { try await self.enteredCopy(proof) }
    }

    private func enteredCopy(_ proof: NativeSyncKitProof) async throws -> NativeSyncEntry {
        let account = try await ownerAccount()
        if let pending = try await services.keys.pendingRemoval(spaceID: spaceID), pending.stepSixStarted {
            _ = try await continuedRemoval(pending)
        }
        let syncOn = try await services.state.read(spaceID: spaceID) != nil
        let candidate =
            switch proof {
            case .kit(let kit): try await kitCandidate(kit, syncOn: syncOn)
            case .code(let text): try await codeCandidate(text, syncOn: syncOn)
            }
        let vault = try await services.keys.vault(spaceID: spaceID)
        guard continues(candidate, vault: vault) else {
            guard syncOn else { throw NativeSyncError.notContinued }
            return .otherCopy(try otherCopy(candidate))
        }
        try await move(into: candidate, account: account)
        return .entered
    }

    func joinedCopy(_ kit: NativeSyncRecoveryKit, account: String) async throws {
        let candidate = try await kitCandidate(
            kit, syncOn: try await services.state.read(spaceID: spaceID) != nil)
        guard continues(candidate, vault: try await services.keys.vault(spaceID: spaceID)) else {
            throw NativeSyncError.notContinued
        }
        try await move(into: candidate, account: account)
    }

    func kitCandidate(_ kit: NativeSyncRecoveryKit, syncOn: Bool) async throws -> NativeSyncCandidate {
        guard kit.spaceID == spaceID else { throw NativeSyncError.otherBook }
        let vault = try await services.keys.vault(spaceID: spaceID)
        let own = syncOn ? vault?.lastCopy?.salt : nil
        let salts = try await services.transport.zoneSalts(spaceID: spaceID).filter { $0 != own }
        let read = try await kitZones(kit, salts: salts, vault: vault)
        guard read.found.count < 2 else { throw NativeSyncError.twoCopies }
        if let only = read.found.first { return only }
        if read.held { throw NativeSyncError.heldKit }
        if read.unopened { throw NativeSyncError.copyNotOpen }
        throw salts.isEmpty ? NativeSyncError.notEnabled : NativeSyncError.wrongRecoveryKit
    }

    private func kitZones(
        _ kit: NativeSyncRecoveryKit, salts: [Data], vault: NativeSyncVault?
    ) async throws -> NativeSyncKitZones {
        var read = NativeSyncKitZones()
        for salt in salts {
            switch try await zoneRead(salt: salt) {
            case .noZone, nil: continue
            case .noRecord: read.unopened = true
            case .record(let zone):
                guard zone.salt == salt, let key = openedZone(zone, with: kit) else { continue }
                if neverHeld(kit, zone: zone, vault: vault) {
                    read.found.append(.init(zone: zone, key: key, kit: kit))
                } else {
                    read.held = true
                }
            }
        }
        return read
    }

    private func codeCandidate(_ text: String, syncOn: Bool) async throws -> NativeSyncCandidate {
        guard let vault = try await services.keys.vault(spaceID: spaceID),
            let grantKey = try await services.keys.grantKey(spaceID: spaceID),
            vault.wrongCodes < Self.wrongCodeLimit
        else { throw NativeSyncError.wholeKitNeeded }
        let code: NativeSyncKitCode
        do {
            code = try NativeSyncKitCode(text: text)
        } catch {
            throw NativeSyncError.wrongKitCode
        }
        let own = syncOn ? vault.lastCopy?.salt : nil
        var granted: [NativeSyncCandidate] = []
        for salt in try await services.transport.zoneSalts(spaceID: spaceID) where salt != own {
            if let candidate = try await grantedCandidate(salt: salt, grantKey: grantKey, vault: vault) {
                granted.append(candidate)
            }
        }
        guard !granted.isEmpty, granted.count <= Self.codeLimit else { throw NativeSyncError.wholeKitNeeded }
        let matching = try granted.filter { try services.crypto.kitCode(of: $0.kit).matches(code) }
        guard !matching.isEmpty else {
            try await countWrongCode()
            throw NativeSyncError.wrongKitCode
        }
        guard matching.count == 1 else { throw NativeSyncError.wholeKitNeeded }
        return matching[0]
    }

    func grantedCandidate(
        salt: Data, grantKey: NativeSyncGrantKey, vault: NativeSyncVault
    ) async throws -> NativeSyncCandidate? {
        guard case .record(let zone) = try await zoneRead(salt: salt),
            zone.salt == salt,
            let grant = try await grantRead(grantKey.syncID, salt: salt),
            let kit = openedGrant(grant, with: grantKey, salt: salt),
            neverHeld(kit, zone: zone, vault: vault),
            let key = openedZone(zone, with: kit)
        else { return nil }
        return .init(zone: zone, key: key, kit: kit)
    }

    func zoneRead(salt: Data) async throws -> NativeSyncZoneRead? {
        do {
            return try await services.transport.zoneKeyRecord(salt: salt, spaceID: spaceID)
        } catch NativeSyncError.damaged {
            return nil
        }
    }

    func grantRead(_ syncID: NativeSyncID, salt: Data) async throws -> NativeSyncGrant? {
        do {
            return try await services.transport.grant(for: syncID, salt: salt, spaceID: spaceID)
        } catch NativeSyncError.damaged {
            return nil
        }
    }

    func continues(_ candidate: NativeSyncCandidate, vault: NativeSyncVault?) -> Bool {
        guard let last = vault?.lastCopy else { return true }
        if candidate.zone.salt == last.salt { return candidate.zone == last.zoneRecord }
        let mark = services.crypto.kitMark(of: candidate.kit)
        return candidate.zone.parents.contains {
            $0.salt == last.salt
                && services.crypto.isValid(
                    $0, parent: last.parentKey, copySalt: candidate.zone.salt, kitMark: mark, spaceID: spaceID)
        }
    }

    func otherCopy(_ candidate: NativeSyncCandidate) throws -> NativeSyncOtherCopy {
        .init(
            salt: candidate.zone.salt, copyCheck: try services.crypto.copyCheck(of: candidate.kit),
            kit: candidate.kit.code)
    }

    private func move(into candidate: NativeSyncCandidate, account: String) async throws {
        if let pending = try await services.keys.pendingRemoval(spaceID: spaceID), !pending.stepSixStarted {
            try await endUnfinished(pending)
        }
        let previous = try await services.state.read(spaceID: spaceID)
        try await enter(candidate.zone, key: candidate.key, kit: candidate.kit)
        try await services.state.save(restartedState(salt: candidate.zone.salt, from: previous), spaceID: spaceID)
        try await remember(generation: candidate.zone.generation, account: account)
        await announceNow()
    }

    func restartedState(salt: Data, from previous: NativeSyncState?) -> NativeSyncState {
        previous?.restarted(salt: salt) ?? freshState(salt: salt)
    }

    private func neverHeld(
        _ kit: NativeSyncRecoveryKit, zone: NativeSyncZoneKeyRecord, vault: NativeSyncVault?
    ) -> Bool {
        guard let vault, vault.held(kitMark: services.crypto.kitMark(of: kit)) else { return true }
        return vault.lastCopy?.zoneRecord == zone
    }

    private func countWrongCode() async throws {
        guard var vault = try await services.keys.vault(spaceID: spaceID) else { return }
        vault.countWrongCode()
        try await services.keys.write(vault)
    }

    func openedZone(_ zone: NativeSyncZoneKeyRecord, with kit: NativeSyncRecoveryKit) -> NativeSyncKey? {
        do { return try services.crypto.openZone(zone, with: kit) } catch { return nil }
    }

    func openedGrant(
        _ grant: NativeSyncGrant, with key: NativeSyncGrantKey, salt: Data
    ) -> NativeSyncRecoveryKit? {
        do {
            return try services.crypto.openGrant(grant, with: key, salt: salt, spaceID: spaceID)
        } catch {
            return nil
        }
    }
}
