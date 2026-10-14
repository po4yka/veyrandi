public import Foundation

/// Cleanup continues only a durable deletion receipt. No archived or new financial authority is activated.
public protocol NativeLocalDeletionRecoveryStore: Sendable {
    func pendingDeletionCleanup() async throws -> [NativeLocalBookDeletionReceipt]
    func retryDeletionCleanup(operationID: UUID, expected: NativeLocalRegistryBasis) async throws
        -> NativeLocalBookDeletionAcceptance
}
