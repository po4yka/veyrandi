public import Foundation
import SwiftData
public import VeyrandiApplication
public import VeyrandiCore

extension SwiftDataLocalDataRegistry {
    /// Personal keeps its built-in name. The new name replaces only the name of the descriptor.
    public func rename(
        spaceID: SpaceID, to name: String, from registry: NativeLocalRegistryRead
    ) async throws -> NativeLocalRegistryRead {
        try LedgerStoreGate.withOrderedStores([registryURL]) {
            try Task.checkCancellation()
            let context = makeContext()
            guard let retained = try load(context) else { throw DomainValidationError.conflict }
            var next = retained.value
            guard let index = next.read.books.firstIndex(where: { $0.spaceID == spaceID }) else {
                throw DomainValidationError.scopeMismatch
            }
            let book = next.read.books[index]
            guard case .restored = book.location else { throw DomainValidationError.scopeMismatch }
            guard next.read == registry else { throw DomainValidationError.conflict }
            var books = next.read.books
            books[index] = try NativeLocalBook(
                spaceID: book.spaceID, storeID: book.storeID, name: name, location: book.location)
            next.read = try .init(
                basis: .init(
                    storeID: next.read.basis.storeID, principal: next.read.basis.principal,
                    revision: next.read.basis.revision.advanced()),
                books: books, selectedSpaceID: next.read.selectedSpaceID)
            retained.record.contents = try encode(next)
            try Task.checkCancellation(); try context.save()
            return next.read
        }
    }
}
