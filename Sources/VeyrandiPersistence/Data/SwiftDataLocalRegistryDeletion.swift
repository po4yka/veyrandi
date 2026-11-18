public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

extension SwiftDataLocalDataRegistry {
    public func prepareDeletion(
        source: CalculationReadBasis, replacementSpaceID: SpaceID?
    ) async throws -> NativeReviewedLocalBookDeletion {
        let first = try await read()
        guard let book = first.books.first(where: { $0.spaceID == source.spaceID }),
            replacementSpaceID == nil || first.books.contains(where: { $0.spaceID == replacementSpaceID })
        else { throw DomainValidationError.scopeMismatch }
        let replacement = first.books.first { $0.spaceID == replacementSpaceID }
        let paths = [registryURL, book.ledgerURL(in: root)] + (replacement.map { [$0.ledgerURL(in: root)] } ?? [])
        return try LedgerStoreGate.withOrderedStores(paths) {
            guard try load(makeContext())?.value.read == first else { throw DomainValidationError.conflict }
            let actual = try NativeLocalDataDisk.read(
                url: book.ledgerURL(in: root), spaceID: book.spaceID, owner: owner)
            guard actual.basis == source else { throw DomainValidationError.conflict }
            let target = try replacement.map {
                try NativeLocalDataDisk.read(url: $0.ledgerURL(in: root), spaceID: $0.spaceID, owner: owner).basis
            }
            return try .init(registry: first, source: actual.basis, replacement: target)
        }
    }

    public func delete(
        _ review: NativeReviewedLocalBookDeletion, at instant: Date
    ) async throws -> NativeLocalBookDeletionAcceptance {
        guard let book = review.registry.books.first(where: { $0.spaceID == review.source.spaceID }) else {
            throw DomainValidationError.scopeMismatch
        }
        let replacement = review.registry.books.first { $0.spaceID == review.replacement?.spaceID }
        let paths =
            [registryURL, restoreIntentsURL] + book.ownedFiles(in: root)
            + (replacement.map { [$0.ledgerURL(in: root)] } ?? [])
        return try LedgerStoreGate.withOrderedStores(paths) {
            try acceptDeletion(review, book: book, replacement: replacement, at: instant)
        }
    }

    public func deletionReceipt(operationID: UUID) async throws -> NativeLocalBookDeletionReceipt? {
        try LedgerStoreGate.withOrderedStores([registryURL]) {
            try load(makeContext())?.value.deletions.first { $0.receipt.operationID == operationID }?.receipt
        }
    }

    private func acceptDeletion(
        _ review: NativeReviewedLocalBookDeletion, book: NativeLocalBook, replacement: NativeLocalBook?,
        at instant: Date
    ) throws -> NativeLocalBookDeletionAcceptance {
        try Task.checkCancellation()
        let context = makeContext()
        guard let retained = try load(context), retained.value.read.basis.storeID == review.registry.basis.storeID
        else {
            throw DomainValidationError.conflict
        }
        let digest = try NativeLocalDeletionReviewWire(review).digest()
        if let prior = retained.value.deletions.first(where: { $0.receipt.operationID == review.operationID }) {
            guard prior.receipt.canonicalDigest == digest else { throw DomainValidationError.conflict }
            return try finishCleanup(prior, retained: retained, context: context)
        }
        guard retained.value.read == review.registry,
            !retained.value.receipts.contains(where: { $0.operationID == review.operationID }),
            !retained.value.retiredRestores.contains(where: { $0.operationID == review.operationID }),
            !retained.value.selections.contains(where: { $0.operationID == review.operationID }),
            !retained.value.creations.contains(where: { $0.operationID == review.operationID }),
            !retained.value.retiredCreations.contains(where: { $0.operationID == review.operationID })
        else { throw DomainValidationError.conflict }
        let current = try NativeLocalDataDisk.read(url: book.ledgerURL(in: root), spaceID: book.spaceID, owner: owner)
        guard current.basis == review.source else { throw DomainValidationError.conflict }
        if let replacement {
            let target = try NativeLocalDataDisk.read(
                url: replacement.ledgerURL(in: root), spaceID: replacement.spaceID, owner: owner)
            guard target.basis == review.replacement else { throw DomainValidationError.conflict }
        }
        let state = try NativeLocalDeletionState(
            receipt: .init(
                operationID: review.operationID, canonicalDigest: digest, deletedSpaceID: book.spaceID,
                deletedStoreID: book.storeID, deletedDirectoryID: book.restoredDirectoryID,
                replacementSpaceID: replacement?.spaceID, acceptedAt: instant), cleanupBook: book)
        var next = retained.value
        next.read = try .init(
            basis: .init(
                storeID: next.read.basis.storeID, principal: owner.id, revision: next.read.basis.revision.advanced()),
            books: next.read.books.filter { $0.spaceID != book.spaceID }, selectedSpaceID: replacement?.spaceID)
        try retireCreationAndRestoreReceipts(book, contents: &next, at: instant)
        next.deletions.append(state)
        retained.record.contents = try encode(next)
        do { try observer?(.beforeSave); try Task.checkCancellation(); try context.save() } catch {
            context.rollback(); throw error
        }
        retireMountedStores(book)
        try observer?(.afterSaveBeforeAcknowledgement)
        return try finishCleanup(state, retained: (retained.record, next), context: context)
    }

    private func retireCreationAndRestoreReceipts(
        _ book: NativeLocalBook, contents: inout NativeLocalRegistryContents, at instant: Date
    ) throws {
        let restored = contents.receipts.filter { $0.destinations.contains(where: { $0.book.spaceID == book.spaceID }) }
        contents.receipts.removeAll { restored.contains($0) }
        contents.retiredRestores += try restored.map {
            try .init(
                operationID: $0.operationID, canonicalDigest: $0.canonicalDigest,
                destinationSpaceIDs: $0.destinations.map { $0.book.spaceID },
                destinationStoreIDs: $0.destinations.map { $0.book.storeID }, retiredAt: instant)
        }
        let created = contents.creations.filter { $0.book.spaceID == book.spaceID }
        contents.creations.removeAll { created.contains($0) }
        contents.retiredCreations += try created.map {
            guard let directoryID = $0.book.restoredDirectoryID else { throw DomainValidationError.scopeMismatch }
            return try .init(
                operationID: $0.operationID, canonicalDigest: $0.canonicalDigest, spaceID: $0.book.spaceID,
                storeID: $0.book.storeID, directoryID: directoryID, retiredAt: instant)
        }
    }

    private func retireMountedStores(_ book: NativeLocalBook) { Self.retireStores(of: book, root: root) }

    private static func retireStores(of book: NativeLocalBook, root: URL) {
        for url in book.ownedFiles(in: root) { LedgerStoreGate.forStore(url).retire(spaceID: book.spaceID) }
    }

    /// The gates of a process are new after a start. The deletion list names each deleted book whose files are
    /// still on disk, so the registry retires those books again when it opens, before any store of a book opens.
    /// A registry row that cannot be read retires nothing here; each registry read reports it.
    static func retireDeletedBooks(in container: ModelContainer, root: URL, registryURL: URL) {
        LedgerStoreGate.forStore(registryURL).criticalSection.withLock { _ in
            let context = ModelContext(container)
            guard let record = try? context.fetch(FetchDescriptor<StoredNativeLocalRegistry>()).first,
                let value = try? JSONDecoder().decode(NativeLocalRegistryWire.self, from: record.contents).value()
            else { return }
            for book in value.deletions.compactMap(\.cleanupBook) { retireStores(of: book, root: root) }
        }
    }

    func finishCleanup(
        _ state: NativeLocalDeletionState,
        retained: (record: StoredNativeLocalRegistry, value: NativeLocalRegistryContents), context: ModelContext
    ) throws -> NativeLocalBookDeletionAcceptance {
        guard let book = state.cleanupBook else {
            return .init(receipt: state.receipt, registry: retained.value.read, cleanup: .complete)
        }
        retireMountedStores(book)
        do {
            try retireRestoreInputs(book: book, registry: retained.value)
            try NativeLocalBookDiskCleanup.remove(book, root: root, observer: cleanupObserver)
            var next = retained.value
            guard let index = next.deletions.firstIndex(where: { $0.receipt.operationID == state.receipt.operationID })
            else {
                throw DomainValidationError.conflict
            }
            next.deletions[index].cleanupBook = nil
            retained.record.contents = try encode(next); try context.save()
            return .init(receipt: state.receipt, registry: next.read, cleanup: .complete)
        } catch {
            context.rollback()
            return .init(receipt: state.receipt, registry: retained.value.read, cleanup: .deferred)
        }
    }
}
