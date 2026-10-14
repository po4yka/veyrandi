import CryptoKit
import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeLocalSelectionReviewWire: Encodable {
    let operationID: UUID
    let registry: NativeLocalRegistryReadWire
    let source: LedgerWireCalculationBasis
    let target: LedgerWireCalculationBasis
    init(_ value: NativeReviewedLocalBookSelection) {
        operationID = value.operationID; registry = .init(value.registry)
        source = .init(value.source); target = .init(value.target)
    }
    func digest() throws -> Data {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        return Data(SHA256.hash(data: try encoder.encode(self)))
    }
}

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
