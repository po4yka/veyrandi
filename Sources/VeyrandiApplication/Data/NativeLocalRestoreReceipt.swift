public import Foundation
public import VeyrandiCore

public struct NativeLocalRestoreReceipt: Hashable, Sendable {
    public let operationID: UUID
    public let canonicalDigest: Data
    public let acceptedAt: Date
    public let destinations: [NativeLocalRestoreDestination]
    public let unopenedSpaceID: SpaceID?
    public init(
        operationID: UUID, canonicalDigest: Data, acceptedAt: Date, destinations: [NativeLocalRestoreDestination],
        unopenedSpaceID: SpaceID? = nil
    ) throws {
        guard canonicalDigest.count == 32, acceptedAt.timeIntervalSinceReferenceDate.isFinite,
            !destinations.isEmpty, Set(destinations.map { $0.book.spaceID }).count == destinations.count
        else { throw DomainValidationError.invalidValue("restore receipt") }
        self.operationID = operationID; self.canonicalDigest = canonicalDigest
        self.acceptedAt = acceptedAt; self.destinations = destinations; self.unopenedSpaceID = unopenedSpaceID
    }
}

public struct NativeLocalRestoreTombstone: Hashable, Sendable {
    public let operationID: UUID
    public let canonicalDigest: Data
    public let destinationSpaceIDs: [SpaceID]
    public let destinationStoreIDs: [UUID]
    public let retiredAt: Date
    public init(
        operationID: UUID, canonicalDigest: Data, destinationSpaceIDs: [SpaceID],
        destinationStoreIDs: [UUID], retiredAt: Date
    ) throws {
        guard canonicalDigest.count == 32, retiredAt.timeIntervalSinceReferenceDate.isFinite,
            !destinationSpaceIDs.isEmpty, destinationSpaceIDs.count == destinationStoreIDs.count,
            Set(destinationSpaceIDs).count == destinationSpaceIDs.count,
            Set(destinationStoreIDs).count == destinationStoreIDs.count
        else { throw DomainValidationError.invalidValue("restore retirement") }
        self.operationID = operationID; self.canonicalDigest = canonicalDigest
        self.destinationSpaceIDs = destinationSpaceIDs; self.destinationStoreIDs = destinationStoreIDs
        self.retiredAt = retiredAt
    }
}

public enum NativeLocalRestoreLookup: Hashable, Sendable {
    case accepted(NativeLocalRestoreReceipt)
    case deleted(NativeLocalRestoreTombstone)
}
