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
