public import Foundation
public import VeyrandiApplication
import VeyrandiCore

extension SwiftDataLocalDataRegistry: NativeLocalDeletionRecoveryStore {
    public func pendingDeletionCleanup() async throws -> [NativeLocalBookDeletionReceipt] {
        try LedgerStoreGate.withOrderedStores([registryURL]) {
            guard let current = try load(makeContext())?.value else { throw DomainValidationError.conflict }
            return current.deletions.filter { $0.cleanupBook != nil }.map(\.receipt)
        }
    }
    public func retryDeletionCleanup(
        operationID: UUID, expected: NativeLocalRegistryBasis
    ) async throws -> NativeLocalBookDeletionAcceptance {
        let cleanupBook = try LedgerStoreGate.withOrderedStores([registryURL]) {
            guard let current = try load(makeContext())?.value, current.read.basis == expected,
                let original = current.deletions.first(where: { $0.receipt.operationID == operationID })
            else { throw DomainValidationError.conflict }
            return original.cleanupBook
        }
        let paths = [registryURL, restoreIntentsURL] + (cleanupBook?.ownedFiles(in: root) ?? [])
        return try LedgerStoreGate.withOrderedStores(paths) {
            let context = makeContext()
            guard let current = try load(context), current.value.read.basis == expected,
                let original = current.value.deletions.first(where: { $0.receipt.operationID == operationID }),
                original.cleanupBook == cleanupBook
            else { throw DomainValidationError.conflict }
            return try finishCleanup(original, retained: current, context: context)
        }
    }
}
