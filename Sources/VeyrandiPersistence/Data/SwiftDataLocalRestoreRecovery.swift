public import Foundation
import SwiftData
public import VeyrandiApplication
public import VeyrandiCore

extension SwiftDataLocalDataRegistry: NativeLocalRestoreRecoveryStore {
    var restoreIntentsURL: URL { root.appending(path: "restore-intents.sqlite") }

    public func retain(_ intent: NativeProtectedLocalRestore, review: NativeReviewedLocalRestore) async throws {
        let source = try NativeLocalRestoreSource(review, root: root, owner: owner)
        try LedgerStoreGate.withOrderedStores(restorePaths(source.url)) {
            try Task.checkCancellation()
            guard let current = try load(makeContext())?.value, current.read == review.registry,
                intent.registryBasis == review.registry.basis,
                intent.sourceSpaceID == review.registry.selectedSpaceID,
                intent.identity.operationID == review.operationID,
                try NativeLocalRestoreReviewWire(review).digest() == intent.canonicalDigest,
                try source.matches(current.read)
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
        let source = try NativeLocalRestoreSource(review, root: root, owner: owner)
        return try LedgerStoreGate.withOrderedStores(restorePaths(source.url)) {
            guard let current = try load(makeContext())?.value else { throw DomainValidationError.conflict }
            let context = try intentContext()
            let record = try NativeRestoreIntentDisk.records(context, basis: current.read.basis)
                .first { $0.operationKey == review.operationID.uuidString }
            guard let record, try NativeRestoreIntentDisk.value(record) == intent,
                try NativeLocalRestoreReviewWire(review).digest() == intent.canonicalDigest
            else { throw DomainValidationError.conflict }
            let accepted = try accept(source, at: instant)
            context.delete(record)
            do { try context.save() } catch { context.rollback(); throw error }
            return accepted
        }
    }

    public func abandonRestore(
        _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
    ) async throws -> NativeLocalRestoreLookup? {
        let source = try NativeLocalRestoreSource(original, root: root, owner: owner)
        return try LedgerStoreGate.withOrderedStores(restorePaths(source.url)) {
            try Task.checkCancellation()
            guard let current = try load(makeContext())?.value else { throw DomainValidationError.conflict }
            try source.requireRecovery(current.read, expected: expected)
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

    public func restoreResults() async throws -> [NativeLocalRestoreLookup] {
        try LedgerStoreGate.withOrderedStores([registryURL]) {
            guard let current = try load(makeContext())?.value else { throw DomainValidationError.conflict }
            return current.receipts.map(NativeLocalRestoreLookup.accepted)
                + current.retiredRestores.map(NativeLocalRestoreLookup.deleted)
        }
    }

    public func unopenedSpaces() async throws -> [SpaceID: Date] {
        var spaces: [SpaceID: Date] = [:]
        for case .accepted(let receipt) in try await restoreResults() {
            guard let space = receipt.unopenedSpaceID else { continue }
            spaces[space] = max(spaces[space] ?? receipt.acceptedAt, receipt.acceptedAt)
        }
        return spaces
    }

    func restorePaths(_ source: URL?) -> [URL] {
        [registryURL, restoreIntentsURL] + (source.map { [$0] } ?? [])
    }
    func intentContext() throws -> ModelContext {
        try NativeRestoreIntentDisk.context(url: restoreIntentsURL, allowsSave: storageAllowsSave)
    }
}
