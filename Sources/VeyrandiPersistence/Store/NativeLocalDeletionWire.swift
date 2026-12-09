import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeLocalDeletionState: Sendable {
    let receipt: NativeLocalBookDeletionReceipt
    var cleanupBook: NativeLocalBook?
}

struct NativeLocalDeletionWire: Codable {
    let operationID: UUID
    let canonicalDigest: Data
    let deletedSpaceID: UUID
    let deletedStoreID: UUID
    let deletedDirectoryID: UUID?
    let replacementSpaceID: UUID?
    let acceptedAt: Date
    let cleanupBook: NativeLocalBookWire?
    init(_ value: NativeLocalDeletionState) {
        operationID = value.receipt.operationID; canonicalDigest = value.receipt.canonicalDigest
        deletedSpaceID = value.receipt.deletedSpaceID.rawValue
        deletedStoreID = value.receipt.deletedStoreID; deletedDirectoryID = value.receipt.deletedDirectoryID
        replacementSpaceID = value.receipt.replacementSpaceID?.rawValue
        acceptedAt = value.receipt.acceptedAt; cleanupBook = value.cleanupBook.map(NativeLocalBookWire.init)
    }
    func value() throws -> NativeLocalDeletionState {
        let book = try cleanupBook?.value()
        guard book == nil || book?.spaceID.rawValue == deletedSpaceID else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            receipt: .init(
                operationID: operationID, canonicalDigest: canonicalDigest, deletedSpaceID: .init(deletedSpaceID),
                deletedStoreID: deletedStoreID, deletedDirectoryID: deletedDirectoryID,
                replacementSpaceID: replacementSpaceID.map(SpaceID.init), acceptedAt: acceptedAt), cleanupBook: book)
    }
}
