public import Foundation
import SwiftData
public import VeyrandiApplication
public import VeyrandiCore

extension SwiftDataLocalDataRegistry {
    public func prepareCreation(name: String) async throws -> NativeReviewedLocalBookCreation {
        let registry = try await read()
        let book = try NativeLocalBook(
            spaceID: SpaceID(), storeID: UUID(), name: name, location: .restored(directoryID: UUID()))
        return try .init(registry: registry, book: book)
    }
    /// A new empty book with the identity of a book in iCloud, so that this device can join its sync.
    public func prepareSyncedCreation(spaceID: SpaceID, name: String) async throws -> NativeReviewedLocalBookCreation {
        let registry = try await read()
        let book = try NativeLocalBook(
            spaceID: spaceID, storeID: UUID(), name: name, location: .restored(directoryID: UUID()))
        return try .init(registry: registry, book: book)
    }
    public func create(
        _ review: NativeReviewedLocalBookCreation, at instant: Date
    ) async throws -> NativeLocalBookCreationAcceptance {
        try LedgerStoreGate.withOrderedStores([registryURL, review.book.ledgerURL(in: root)]) {
            try acceptCreation(review, at: instant)
        }
    }
    public func creationReceipt(operationID: UUID) async throws -> NativeLocalBookCreationLookup? {
        try LedgerStoreGate.withOrderedStores([registryURL]) {
            guard let value = try load(makeContext())?.value else { return nil }
            if let retired = value.retiredCreations.first(where: { $0.operationID == operationID }) {
                return .deleted(retired)
            }
            return value.creations.first { $0.operationID == operationID }.map(NativeLocalBookCreationLookup.accepted)
        }
    }
    private func acceptCreation(
        _ review: NativeReviewedLocalBookCreation, at instant: Date
    ) throws -> NativeLocalBookCreationAcceptance {
        try Task.checkCancellation()
        let context = makeContext()
        guard let retained = try load(context), retained.value.read.basis.storeID == review.registry.basis.storeID,
            !retained.value.retiredCreations.contains(where: { $0.operationID == review.operationID })
        else { throw DomainValidationError.conflict }
        let digest = try NativeLocalCreationReviewWire(review).digest()
        if let prior = retained.value.creations.first(where: { $0.operationID == review.operationID }) {
            guard prior.canonicalDigest == digest,
                retained.value.read.books.contains(where: { $0.spaceID == prior.book.spaceID })
            else {
                throw DomainValidationError.conflict
            }
            return .init(receipt: prior, registry: retained.value.read)
        }
        try requireFreshCreation(review, contents: retained.value)
        let directory = review.book.directoryURL(in: root)
        var staged = false, saved = false
        do {
            try stageFreshBook(review.book); staged = true
            let receipt = try NativeLocalBookCreationReceipt(
                operationID: review.operationID, canonicalDigest: digest, book: review.book, acceptedAt: instant)
            var next = retained.value
            next.read = try .init(
                basis: .init(
                    storeID: next.read.basis.storeID, principal: owner.id, revision: next.read.basis.revision.advanced()
                ),
                books: next.read.books + [review.book], selectedSpaceID: review.book.spaceID)
            next.creations.append(receipt)
            retained.record.contents = try encode(next)
            try observer?(.beforeSave); try Task.checkCancellation(); try context.save(); saved = true
            try observer?(.afterSaveBeforeAcknowledgement)
            return .init(receipt: receipt, registry: next.read)
        } catch {
            if !saved {
                context.rollback()
                if staged { try FileManager.default.removeItem(at: directory) }
            }
            throw error
        }
    }
    private func requireFreshCreation(
        _ review: NativeReviewedLocalBookCreation, contents: NativeLocalRegistryContents
    ) throws {
        guard contents.read == review.registry,
            !contents.receipts.contains(where: { $0.operationID == review.operationID }),
            !contents.retiredRestores.contains(where: { $0.operationID == review.operationID }),
            !contents.selections.contains(where: { $0.operationID == review.operationID }),
            !contents.deletions.contains(where: { $0.receipt.operationID == review.operationID }),
            !contents.deletions.contains(where: {
                $0.receipt.deletedSpaceID == review.book.spaceID || $0.receipt.deletedStoreID == review.book.storeID
                    || $0.receipt.deletedDirectoryID == review.book.restoredDirectoryID
            }),
            !contents.retiredRestores.contains(where: {
                $0.destinationSpaceIDs.contains(review.book.spaceID)
                    || $0.destinationStoreIDs.contains(review.book.storeID)
            })
        else { throw DomainValidationError.conflict }
    }
    private func stageFreshBook(_ book: NativeLocalBook) throws {
        let parent = root.appending(path: "books", directoryHint: .isDirectory)
        let directory = book.directoryURL(in: root)
        guard !FileManager.default.fileExists(atPath: directory.path),
            directory.deletingLastPathComponent().resolvingSymlinksInPath().path == parent.path
        else { throw DomainValidationError.conflict }
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        do {
            _ = try NativeLocalDataDisk.install(
                book: LedgerBook(spaceID: book.spaceID), descriptor: book, root: root, owner: owner)
            try NativeLocalProvenanceDisk.install([], book: book, root: root)
        } catch {
            try FileManager.default.removeItem(at: directory)
            throw error
        }
    }
}
