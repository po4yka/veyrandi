public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

extension SwiftDataLocalDataRegistry {
    /// The registry keeps this number of the newest selection receipts. A receipt serves the retry of a selection
    /// whose acknowledgement was lost, so only recent ones are of use.
    static let selectionReceiptLimit = 32

    public func prepareSelection(
        spaceID: SpaceID, source: CalculationReadBasis
    ) async throws -> NativeReviewedLocalBookSelection {
        let registry = try await read()
        let paths = try selectionPaths(registry, source: source.spaceID, target: spaceID)
        return try LedgerStoreGate.withOrderedStores([paths.source, paths.target, registryURL]) {
            guard let current = try load(makeContext()), current.value.read == registry else {
                throw DomainValidationError.conflict
            }
            let active = try NativeLocalDataDisk.read(url: paths.source, spaceID: source.spaceID, owner: owner)
            guard active.basis == source else { throw DomainValidationError.conflict }
            let target = try NativeLocalDataDisk.read(url: paths.target, spaceID: spaceID, owner: owner)
            return try .init(registry: registry, source: source, target: target.basis)
        }
    }
    public func select(
        _ review: NativeReviewedLocalBookSelection, at instant: Date
    ) async throws -> NativeLocalBookSelectionAcceptance {
        let paths = try selectionPaths(review.registry, source: review.source.spaceID, target: review.target.spaceID)
        return try LedgerStoreGate.withOrderedStores([paths.source, paths.target, registryURL]) {
            try acceptSelection(review, sourceURL: paths.source, targetURL: paths.target, at: instant)
        }
    }
    public func selectionReceipt(operationID: UUID) async throws -> NativeLocalBookSelectionReceipt? {
        try LedgerStoreGate.forStore(registryURL).criticalSection.withLock { _ in
            try load(makeContext())?.value.selections.first { $0.operationID == operationID }
        }
    }

    private func selectionPaths(
        _ registry: NativeLocalRegistryRead, source: SpaceID, target: SpaceID
    ) throws -> (source: URL, target: URL) {
        guard let from = registry.books.first(where: { $0.spaceID == source }),
            let targetBook = registry.books.first(where: { $0.spaceID == target })
        else { throw DomainValidationError.scopeMismatch }
        return (from.ledgerURL(in: root), targetBook.ledgerURL(in: root))
    }

    private func acceptSelection(
        _ review: NativeReviewedLocalBookSelection, sourceURL: URL, targetURL: URL, at instant: Date
    ) throws -> NativeLocalBookSelectionAcceptance {
        try Task.checkCancellation()
        let context = makeContext()
        guard let retained = try load(context), retained.value.read.basis.storeID == review.registry.basis.storeID,
            retained.value.read.basis.principal == review.registry.basis.principal
        else { throw DomainValidationError.conflict }
        let paths = try selectionPaths(
            retained.value.read, source: review.source.spaceID, target: review.target.spaceID)
        guard paths.source == sourceURL, paths.target == targetURL else { throw DomainValidationError.conflict }
        let source = try NativeLocalDataDisk.read(url: sourceURL, spaceID: review.source.spaceID, owner: owner)
        let target = try NativeLocalDataDisk.read(url: targetURL, spaceID: review.target.spaceID, owner: owner)
        let digest = try NativeLocalSelectionReviewWire(review).digest()
        if let prior = retained.value.selections.first(where: { $0.operationID == review.operationID }) {
            try requireReplayIdentity(source.basis, expected: review.source)
            try requireReplayIdentity(target.basis, expected: review.target)
            guard prior.canonicalDigest == digest else { throw DomainValidationError.conflict }
            return .init(receipt: prior, registry: retained.value.read)
        }
        guard source.basis == review.source, target.basis == review.target,
            retained.value.read == review.registry,
            !retained.value.receipts.contains(where: { $0.operationID == review.operationID }),
            !retained.value.retiredRestores.contains(where: { $0.operationID == review.operationID }),
            !retained.value.deletions.contains(where: { $0.receipt.operationID == review.operationID }),
            !retained.value.creations.contains(where: { $0.operationID == review.operationID }),
            !retained.value.retiredCreations.contains(where: { $0.operationID == review.operationID })
        else { throw DomainValidationError.conflict }
        let receipt = try NativeLocalBookSelectionReceipt(
            operationID: review.operationID, canonicalDigest: digest, sourceSpaceID: source.basis.spaceID,
            targetSpaceID: target.basis.spaceID, acceptedAt: instant)
        let next = try NativeLocalRegistryRead(
            basis: .init(
                storeID: retained.value.read.basis.storeID, principal: owner.id,
                revision: retained.value.read.basis.revision.advanced()),
            books: retained.value.read.books, selectedSpaceID: target.basis.spaceID)
        let value = NativeLocalRegistryContents(
            read: next, receipts: retained.value.receipts,
            selections: Array((retained.value.selections + [receipt]).suffix(Self.selectionReceiptLimit)),
            retiredRestores: retained.value.retiredRestores, deletions: retained.value.deletions,
            creations: retained.value.creations, retiredCreations: retained.value.retiredCreations)
        retained.record.contents = try encode(value)
        do {
            try observer?(.beforeSave); try Task.checkCancellation(); try context.save()
        } catch { context.rollback(); throw error }
        try observer?(.afterSaveBeforeAcknowledgement)
        return .init(receipt: receipt, registry: next)
    }

    /// A replay returns the accepted receipt for the same stores. A sync rebuild since then raises the access
    /// generation and can repeat a store generation, so only a later access generation is refused.
    private func requireReplayIdentity(_ current: CalculationReadBasis, expected: CalculationReadBasis) throws {
        guard current.spaceID == expected.spaceID, current.storeID == expected.storeID,
            current.principal == expected.principal,
            current.accessRevision.spaceID == expected.accessRevision.spaceID,
            expected.accessRevision.generation <= current.accessRevision.generation
        else { throw DomainValidationError.conflict }
    }
}
