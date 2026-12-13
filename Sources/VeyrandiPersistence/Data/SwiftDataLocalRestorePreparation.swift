import Foundation
public import VeyrandiApplication
import VeyrandiCore

extension SwiftDataLocalDataRegistry {
    public func inspectRestorePreparation(
        _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
    ) async throws -> NativeLocalRestorePreparationLookup {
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
                guard deleted.canonicalDigest == digest,
                    deleted.destinationSpaceIDs == original.destinations.map({ $0.book.spaceID }),
                    deleted.destinationStoreIDs == original.destinations.map({ $0.book.storeID })
                else { throw DomainValidationError.conflict }
                return .deleted(deleted)
            }
            let records = try NativeRestoreIntentDisk.records(intentContext(), basis: expected)
            guard let record = records.first(where: { $0.operationKey == original.operationID.uuidString }) else {
                try current.requireUnusedOperation(original.operationID)
                try current.requireFreshDestinations(original)
                return .absent
            }
            guard record.canonicalDigest == digest else { throw DomainValidationError.conflict }
            guard let intent = try NativeRestoreIntentDisk.value(record) else { return .cancelled }
            guard intent.registryBasis == original.registry.basis,
                intent.sourceSpaceID == original.registry.selectedSpaceID
            else { throw DomainValidationError.conflict }
            return .pending(intent)
        }
    }
}
