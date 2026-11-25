public import Foundation

public protocol NativeLocalDeletionRecoveryStore: Sendable {
    func pendingDeletionCleanup() async throws -> [NativeLocalBookDeletionReceipt]
    func retryDeletionCleanup(operationID: UUID, expected: NativeLocalRegistryBasis) async throws
        -> NativeLocalBookDeletionAcceptance
}
