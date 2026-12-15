public import Foundation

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
    public func enterCopy(_ proof: NativeSyncKitProof) async throws -> NativeSyncEntry {
        try await queue.run { try await self.enteredCopy(proof) }
    }

    private func enteredCopy(_ proof: NativeSyncKitProof) async throws -> NativeSyncEntry {
        let account = try await enrollment.ownerAccount()
        if let pending = try await services.keys.pendingRemoval(spaceID: spaceID), pending.stepSixStarted {
            _ = try await removal.continuedRemoval(pending)
        }
        let syncOn = try await services.state.read(spaceID: spaceID) != nil
        let candidate =
            switch proof {
            case .kit(let kit): try await enrollment.kitCandidate(kit, syncOn: syncOn)
            case .code(let text): try await enrollment.codeCandidate(text, syncOn: syncOn)
            }
        let vault = try await services.keys.vault(spaceID: spaceID)
        guard enrollment.continues(candidate, vault: vault) else {
            guard syncOn else { throw NativeSyncError.notContinued }
            return .otherCopy(try enrollment.otherCopy(candidate))
        }
        try await move(into: candidate, account: account)
        return .entered
    }

    func joinedCopy(_ kit: NativeSyncRecoveryKit, account: String) async throws {
        let candidate = try await enrollment.kitCandidate(
            kit, syncOn: try await services.state.read(spaceID: spaceID) != nil)
        guard enrollment.continues(candidate, vault: try await services.keys.vault(spaceID: spaceID)) else {
            throw NativeSyncError.notContinued
        }
        try await move(into: candidate, account: account)
    }

    private func move(into candidate: NativeSyncCandidate, account: String) async throws {
        if let pending = try await services.keys.pendingRemoval(spaceID: spaceID), !pending.stepSixStarted {
            try await removal.endUnfinished(pending)
        }
        let previous = try await services.state.read(spaceID: spaceID)
        guard try await services.transport.accountIdentity() == account else {
            throw NativeSyncError.accountUnavailable
        }
        try await enrollment.enter(candidate.zone, key: candidate.key, kit: candidate.kit, account: account)
        try await services.state.save(restartedState(salt: candidate.zone.salt, from: previous), spaceID: spaceID)
        try await enrollment.remember(generation: candidate.zone.generation, account: account)
        await exchange.announceNow()
    }

    func restartedState(salt: Data, from previous: NativeSyncState?) -> NativeSyncState {
        previous?.restarted(salt: salt) ?? exchange.freshState(salt: salt)
    }

}
