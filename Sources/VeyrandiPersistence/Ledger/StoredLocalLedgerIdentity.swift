import Foundation
import SwiftData
import VeyrandiCore

/// Private local-store ownership is independent of the device that authors a financial command.
@Model
final class StoredLocalLedgerIdentity {
    @Attribute(.unique) var spaceID: UUID
    var storeID: UUID
    var ownerID: UUID
    var ownerName: String
    var accessGeneration: UInt64

    init(spaceID: SpaceID, storeID: UUID, owner: LocalIdentity) {
        self.spaceID = spaceID.rawValue; self.storeID = storeID
        ownerID = owner.id.rawValue; ownerName = owner.displayName; accessGeneration = 0
    }

    func require(owner: LocalIdentity, space: SpaceID) throws {
        let retained = try LocalIdentity(id: .init(ownerID), displayName: ownerName)
        guard spaceID == space.rawValue else { throw DomainValidationError.scopeMismatch }
        guard retained.id == owner.id else {
            throw DomainValidationError.invalidState("local ledger owner mismatch")
        }
    }

    func basis(generation: Revision) throws -> CalculationReadBasis {
        let space = SpaceID(spaceID)
        return try .init(
            spaceID: space, principal: .init(ownerID), storeID: storeID, storeGeneration: generation,
            accessRevision: .init(spaceID: space, generation: .init(accessGeneration)))
    }
}

extension CalculationReadBasis {
    /// True for an earlier or equal read of the same store. A rebuilt book can repeat an earlier store generation,
    /// so the store generation orders reads only inside one access generation.
    func isSameStoreNotNewer(than current: CalculationReadBasis) -> Bool {
        guard spaceID == current.spaceID, storeID == current.storeID, principal == current.principal,
            accessRevision.spaceID == current.accessRevision.spaceID
        else { return false }
        if accessRevision.generation != current.accessRevision.generation {
            return accessRevision.generation < current.accessRevision.generation
        }
        return storeGeneration <= current.storeGeneration
    }
}
