import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeLocalSelectionReceiptWire: Codable {
    let operationID: UUID
    let canonicalDigest: Data
    let sourceSpaceID: UUID
    let targetSpaceID: UUID
    let acceptedAt: Date
    init(_ value: NativeLocalBookSelectionReceipt) {
        operationID = value.operationID; canonicalDigest = value.canonicalDigest
        sourceSpaceID = value.sourceSpaceID.rawValue; targetSpaceID = value.targetSpaceID.rawValue
        acceptedAt = value.acceptedAt
    }
    func value() throws -> NativeLocalBookSelectionReceipt {
        try .init(
            operationID: operationID, canonicalDigest: canonicalDigest, sourceSpaceID: .init(sourceSpaceID),
            targetSpaceID: .init(targetSpaceID), acceptedAt: acceptedAt)
    }
}
