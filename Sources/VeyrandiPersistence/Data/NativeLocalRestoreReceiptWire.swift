import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeLocalRestoreReceiptWire: Codable {
    let operationID: UUID
    let canonicalDigest: Data
    let acceptedAt: Date
    let destinations: [NativeLocalDestinationWire]
    init(_ value: NativeLocalRestoreReceipt) {
        operationID = value.operationID; canonicalDigest = value.canonicalDigest; acceptedAt = value.acceptedAt
        destinations = value.destinations.map(NativeLocalDestinationWire.init)
    }
    func value() throws -> NativeLocalRestoreReceipt {
        try .init(
            operationID: operationID, canonicalDigest: canonicalDigest, acceptedAt: acceptedAt,
            destinations: destinations.map { try $0.value() })
    }
}

struct NativeLocalRestoreTombstoneWire: Codable {
    let operationID: UUID
    let canonicalDigest: Data
    let destinationSpaceIDs: [UUID]
    let destinationStoreIDs: [UUID]
    let retiredAt: Date
    init(_ value: NativeLocalRestoreTombstone) {
        operationID = value.operationID; canonicalDigest = value.canonicalDigest
        destinationSpaceIDs = value.destinationSpaceIDs.map(\.rawValue)
        destinationStoreIDs = value.destinationStoreIDs; retiredAt = value.retiredAt
    }
    func value() throws -> NativeLocalRestoreTombstone {
        try .init(
            operationID: operationID, canonicalDigest: canonicalDigest,
            destinationSpaceIDs: destinationSpaceIDs.map(SpaceID.init),
            destinationStoreIDs: destinationStoreIDs, retiredAt: retiredAt)
    }
}
