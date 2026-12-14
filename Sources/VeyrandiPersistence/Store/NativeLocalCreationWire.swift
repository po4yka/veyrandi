import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeLocalCreationReceiptWire: Codable {
    let kind: String
    let operationID: UUID
    let canonicalDigest: Data
    let book: NativeLocalBookWire
    let acceptedAt: Date
    init(_ value: NativeLocalBookCreationReceipt) {
        kind = "creation"; operationID = value.operationID; canonicalDigest = value.canonicalDigest
        book = .init(value.book); acceptedAt = value.acceptedAt
    }
    func value() throws -> NativeLocalBookCreationReceipt {
        guard kind == "creation" else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            operationID: operationID, canonicalDigest: canonicalDigest, book: book.value(), acceptedAt: acceptedAt)
    }
}
struct NativeLocalCreationTombstoneWire: Codable {
    let kind: String
    let operationID: UUID
    let canonicalDigest: Data
    let spaceID: UUID
    let storeID: UUID
    let directoryID: UUID
    let retiredAt: Date
    init(_ value: NativeLocalBookCreationTombstone) {
        kind = "creation"; operationID = value.operationID; canonicalDigest = value.canonicalDigest
        spaceID = value.spaceID.rawValue; storeID = value.storeID; directoryID = value.directoryID
        retiredAt = value.retiredAt
    }
    func value() throws -> NativeLocalBookCreationTombstone {
        guard kind == "creation" else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            operationID: operationID, canonicalDigest: canonicalDigest, spaceID: .init(spaceID), storeID: storeID,
            directoryID: directoryID, retiredAt: retiredAt)
    }
}
