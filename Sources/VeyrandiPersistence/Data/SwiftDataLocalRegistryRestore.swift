import Foundation
import SwiftData
import VeyrandiApplication
import VeyrandiCore

extension SwiftDataLocalDataRegistry {
    func accept(
        _ review: NativeReviewedLocalRestore, sourceURL: URL, at instant: Date
    ) throws -> NativeLocalRestoreAcceptance {
        let context = makeContext()
        try Task.checkCancellation()
        guard let retained = try load(context), retained.value.read.basis.storeID == review.registry.basis.storeID,
            retained.value.read.basis.principal == review.source.principal,
            retained.value.read.books.contains(where: {
                $0.spaceID == review.source.spaceID && $0.ledgerURL(in: root) == sourceURL
            })
        else { throw DomainValidationError.conflict }
        guard !retained.value.retiredRestores.contains(where: { $0.operationID == review.operationID }) else {
            throw DomainValidationError.conflict
        }
        let digest = try NativeLocalRestoreReviewWire(review).digest()
        let source = try NativeLocalDataDisk.read(url: sourceURL, spaceID: review.source.spaceID, owner: owner)
        try requireRestoreIdentity(source.basis, expected: review.source)
        if let prior = retained.value.receipts.first(where: { $0.operationID == review.operationID }) {
            guard prior.canonicalDigest == digest else { throw DomainValidationError.conflict }
            return .init(receipt: prior, registry: retained.value.read)
        }
        try retained.value.requireUnusedOperation(review.operationID)
        guard source.basis == review.source, retained.value.read == review.registry else {
            throw DomainValidationError.conflict
        }
        _ = try NativeDataArchiveCodec.encode(review.archive)
        var owned: [URL] = []; var saved = false
        do {
            try install(review, owned: &owned)
            let receipt = try NativeLocalRestoreReceipt(
                operationID: review.operationID, canonicalDigest: digest, acceptedAt: instant,
                destinations: review.destinations)
            let next = try restoredRegistry(retained.value.read, destinations: review.destinations)
            let value = NativeLocalRegistryContents(
                read: next, receipts: retained.value.receipts + [receipt], selections: retained.value.selections,
                retiredRestores: retained.value.retiredRestores, deletions: retained.value.deletions,
                creations: retained.value.creations, retiredCreations: retained.value.retiredCreations)
            retained.record.contents = try encode(value)
            try observer?(.beforeSave); try Task.checkCancellation(); try context.save()
            saved = true
            try observer?(.afterSaveBeforeAcknowledgement)
            return .init(receipt: receipt, registry: next)
        } catch {
            if !saved {
                context.rollback()
                try removeStaging(owned)
            }
            throw error
        }
    }

    private func requireRestoreIdentity(_ current: CalculationReadBasis, expected: CalculationReadBasis) throws {
        guard current.storeID == expected.storeID, current.principal == expected.principal,
            current.accessRevision == expected.accessRevision
        else { throw DomainValidationError.conflict }
    }

    private func removeStaging(_ directories: [URL]) throws {
        for directory in directories { try FileManager.default.removeItem(at: directory) }
    }

    private func restoredRegistry(
        _ previous: NativeLocalRegistryRead, destinations: [NativeLocalRestoreDestination]
    ) throws -> NativeLocalRegistryRead {
        try .init(
            basis: .init(
                storeID: previous.basis.storeID, principal: owner.id, revision: previous.basis.revision.advanced()),
            books: previous.books + destinations.map(\.book), selectedSpaceID: destinations[0].book.spaceID)
    }

    private func install(_ review: NativeReviewedLocalRestore, owned: inout [URL]) throws {
        let parent = root.appending(path: "books", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        for (original, destination) in zip(review.archive.books, review.destinations) {
            let directory = destination.book.directoryURL(in: root)
            guard !FileManager.default.fileExists(atPath: directory.path),
                directory.deletingLastPathComponent().resolvingSymlinksInPath() == parent
            else { throw DomainValidationError.conflict }
            try FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
            owned.append(directory)
            let book = try LedgerRestore.rebuild(original.source.ledger, destination: destination.book.spaceID).book
            _ = try NativeLocalDataDisk.install(
                book: book, descriptor: destination.book, root: root, owner: owner)
            let origin = try NativeDataOriginalSource(
                archiveID: review.archive.id, capturedAt: review.archive.capturedAt,
                source: original.source, inputs: original.inputs, preferences: review.archive.preferences)
            try NativeLocalProvenanceDisk.install(
                original.importedSources + [origin], book: destination.book, root: root)
        }
    }
}
