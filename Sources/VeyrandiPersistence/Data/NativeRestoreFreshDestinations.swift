import Foundation
import VeyrandiApplication
import VeyrandiCore

extension NativeLocalRegistryContents {
    func requireFreshDestinations(_ review: NativeReviewedLocalRestore) throws {
        let spaces = Set(
            read.books.map(\.spaceID) + review.archive.books.map { $0.source.basis.spaceID }
                + deletions.map { $0.receipt.deletedSpaceID }
                + retiredRestores.flatMap(\.destinationSpaceIDs) + retiredCreations.map(\.spaceID))
        let stores = Set(
            read.books.map(\.storeID) + review.archive.books.map { $0.source.basis.storeID }
                + deletions.map { $0.receipt.deletedStoreID }
                + retiredRestores.flatMap(\.destinationStoreIDs) + retiredCreations.map(\.storeID))
        let directories = Set(
            read.books.compactMap(\.restoredDirectoryID)
                + deletions.compactMap { $0.receipt.deletedDirectoryID } + retiredCreations.map(\.directoryID))
        for destination in review.destinations {
            guard let directory = destination.book.restoredDirectoryID,
                !spaces.contains(destination.book.spaceID), !stores.contains(destination.book.storeID),
                !directories.contains(directory)
            else { throw DomainValidationError.conflict }
        }
    }
}
