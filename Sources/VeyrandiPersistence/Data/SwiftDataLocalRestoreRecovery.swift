public import Foundation
import SwiftData
public import VeyrandiApplication
import VeyrandiCore

extension SwiftDataLocalDataRegistry: NativeLocalRestoreRecoveryStore {
    var restoreIntentsURL: URL { root.appending(path: "restore-intents.sqlite") }

    public func retain(_ intent: NativeProtectedLocalRestore, review: NativeReviewedLocalRestore) async throws {
        let sourceURL = try restoreSourceURL(review)
        try LedgerStoreGate.withOrderedStores(restorePaths(sourceURL)) {
            try Task.checkCancellation()
            guard let current = try load(makeContext())?.value, current.read == review.registry,
                intent.registryBasis == review.registry.basis,
                intent.sourceSpaceID == review.registry.selectedSpaceID,
                intent.identity.operationID == review.operationID,
                try NativeLocalRestoreReviewWire(review).digest() == intent.canonicalDigest,
                try requireRestoreAuthority(review, current: current.read, sourceURL: sourceURL)
            else { throw DomainValidationError.conflict }
            let context = try intentContext()
            let records = try NativeRestoreIntentDisk.records(context, basis: current.read.basis)
            if let original = records.first(where: { $0.operationKey == review.operationID.uuidString }) {
                guard try NativeRestoreIntentDisk.value(original) == intent else {
                    throw DomainValidationError.conflict
                }
                return
            }
            try current.requireUnusedOperation(review.operationID)
            try current.requireFreshDestinations(review)
            context.insert(StoredNativeRestoreIntent(intent, bytes: try NativeRestoreIntentDisk.encode(intent)))
            do { try observer?(.beforeSave); try Task.checkCancellation(); try context.save() } catch {
                context.rollback(); throw error
            }
            try observer?(.afterSaveBeforeAcknowledgement)
        }
    }

    public func pendingRestores() async throws -> [NativeProtectedLocalRestore] {
        try LedgerStoreGate.withOrderedStores([registryURL, restoreIntentsURL]) {
            guard let current = try load(makeContext())?.value else { throw DomainValidationError.conflict }
            return try NativeRestoreIntentDisk.records(intentContext(), basis: current.read.basis)
                .compactMap { try NativeRestoreIntentDisk.value($0) }.sorted {
                    $0.identity.operationID.uuidString < $1.identity.operationID.uuidString
                }
        }
    }
    public func pendingRestore(operationID: UUID) async throws -> NativeProtectedLocalRestore? {
        try await pendingRestores().first { $0.identity.operationID == operationID }
    }
    public func executeRetained(
        _ review: NativeReviewedLocalRestore, intent: NativeProtectedLocalRestore, at instant: Date
    ) async throws -> NativeLocalRestoreAcceptance {
        let sourceURL = try restoreSourceURL(review)
        return try LedgerStoreGate.withOrderedStores(restorePaths(sourceURL)) {
            guard let current = try load(makeContext())?.value else { throw DomainValidationError.conflict }
            let context = try intentContext()
            let record = try NativeRestoreIntentDisk.records(context, basis: current.read.basis)
                .first { $0.operationKey == review.operationID.uuidString }
            guard let record, try NativeRestoreIntentDisk.value(record) == intent,
                try NativeLocalRestoreReviewWire(review).digest() == intent.canonicalDigest
            else { throw DomainValidationError.conflict }
            let accepted = try accept(review, sourceURL: sourceURL, at: instant)
            context.delete(record)
            do { try context.save() } catch { context.rollback(); throw error }
            return accepted
        }
    }

    public func abandonRestore(
        _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
    ) async throws -> NativeLocalRestoreLookup? {
        let sourceURL = try restoreSourceURL(original)
        return try LedgerStoreGate.withOrderedStores(restorePaths(sourceURL)) {
            try Task.checkCancellation()
            guard let current = try load(makeContext())?.value, current.read.basis == expected,
                expected.storeID == original.registry.basis.storeID,
                expected.principal == original.registry.basis.principal,
                expected.revision >= original.registry.basis.revision,
                expected != original.registry.basis || current.read == original.registry
            else { throw DomainValidationError.conflict }
            _ = try requireRestoreAuthority(original, current: current.read, sourceURL: sourceURL)
            try requireAbandonmentSource(original, current: current.read, sourceURL: sourceURL)
            let digest = try NativeLocalRestoreReviewWire(original).digest()
            if let accepted = current.receipts.first(where: { $0.operationID == original.operationID }) {
                guard accepted.canonicalDigest == digest, accepted.destinations == original.destinations else {
                    throw DomainValidationError.conflict
                }
                return .accepted(accepted)
            }
            if let deleted = current.retiredRestores.first(where: { $0.operationID == original.operationID }) {
                guard deleted.canonicalDigest == digest else { throw DomainValidationError.conflict }
                return .deleted(deleted)
            }
            let context = try intentContext()
            let records = try NativeRestoreIntentDisk.records(context, basis: expected)
            if let record = records.first(where: { $0.operationKey == original.operationID.uuidString }) {
                guard record.canonicalDigest == digest else { throw DomainValidationError.conflict }
                record.protectedInput = nil
            } else {
                try current.requireUnusedOperation(original.operationID)
                try current.requireFreshDestinations(original)
                context.insert(StoredNativeRestoreIntent(cancelling: original, digest: digest))
            }
            do { try observer?(.beforeSave); try Task.checkCancellation(); try context.save() } catch {
                context.rollback(); throw error
            }
            try retireStaging(operationID: original.operationID, digest: digest, current: current)
            try observer?(.afterSaveBeforeAcknowledgement)
            return nil
        }
    }

    func requireAbandonmentSource(
        _ original: NativeReviewedLocalRestore, current: NativeLocalRegistryRead, sourceURL: URL?
    ) throws {
        if case .selectedBook(let expected) = original.authority {
            guard let sourceURL,
                current.books.contains(where: {
                    $0.spaceID == expected.spaceID && $0.storeID == expected.storeID
                        && $0.ledgerURL(in: root) == sourceURL
                })
            else { throw DomainValidationError.conflict }
            let source = try NativeLocalDataDisk.read(url: sourceURL, spaceID: expected.spaceID, owner: owner)
            guard source.basis.storeGeneration >= expected.storeGeneration else { throw DomainValidationError.conflict }
        }
    }

    public func restoreResults() async throws -> [NativeLocalRestoreLookup] {
        try LedgerStoreGate.withOrderedStores([registryURL]) {
            guard let current = try load(makeContext())?.value else { throw DomainValidationError.conflict }
            return current.receipts.map(NativeLocalRestoreLookup.accepted)
                + current.retiredRestores.map(NativeLocalRestoreLookup.deleted)
        }
    }

    func restoreSourceURL(_ review: NativeReviewedLocalRestore) throws -> URL? {
        switch review.authority {
        case .emptyRegistry: return nil
        case .selectedBook(let source):
            guard let book = review.registry.books.first(where: { $0.spaceID == source.spaceID }) else {
                throw DomainValidationError.scopeMismatch
            }
            return book.ledgerURL(in: root)
        }
    }
    func restorePaths(_ source: URL?) -> [URL] {
        [registryURL, restoreIntentsURL] + (source.map { [$0] } ?? [])
    }
    func intentContext() throws -> ModelContext {
        try NativeRestoreIntentDisk.context(url: restoreIntentsURL, allowsSave: storageAllowsSave)
    }
}
