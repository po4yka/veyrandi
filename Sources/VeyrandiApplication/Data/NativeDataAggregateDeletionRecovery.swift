public import Foundation
import VeyrandiCore

/// Completeness includes owned book files and device-only delivery keys under the original deletion receipt.
public protocol NativeDataDeletionCompleting: Sendable {
    func completeDeletion(_ accepted: NativeLocalBookDeletionAcceptance) async throws
        -> NativeLocalBookDeletionAcceptance
}

public struct NativeDataAggregateDeletionRecovery: NativeLocalDeletionRecoveryStore, NativeDataDeletionCompleting {
    let registry: any NativeLocalDataRegistry
    let files: any NativeLocalDeletionRecoveryStore
    let deliveries: any NativeDeferredDeliveryRetiring
    public init(
        registry: any NativeLocalDataRegistry, files: any NativeLocalDeletionRecoveryStore,
        deliveries: any NativeDeferredDeliveryRetiring
    ) {
        self.registry = registry; self.files = files; self.deliveries = deliveries
    }
    public func completeDeletion(
        _ accepted: NativeLocalBookDeletionAcceptance
    ) async throws -> NativeLocalBookDeletionAcceptance {
        let current = try await registry.read()
        guard current == accepted.registry,
            try await registry.deletionReceipt(operationID: accepted.receipt.operationID) == accepted.receipt
        else {
            throw DomainValidationError.conflict
        }
        let pendingFiles = try await files.pendingDeletionCleanup()
        let keys = try await deliveries.retire(operationID: accepted.receipt.operationID, expected: current.basis)
        guard try await registry.read() == current else { throw DomainValidationError.conflict }
        return .init(
            receipt: accepted.receipt, registry: current,
            cleanup: !pendingFiles.contains(accepted.receipt) && keys == .complete ? .complete : .deferred)
    }
    public func pendingDeletionCleanup() async throws -> [NativeLocalBookDeletionReceipt] {
        let current = try await registry.read()
        var receipts = try await files.pendingDeletionCleanup()
        for operation in try await deliveries.pendingKeyCleanup() {
            guard let receipt = try await registry.deletionReceipt(operationID: operation) else {
                throw DomainValidationError.conflict
            }
            if !receipts.contains(where: { $0.operationID == operation }) { receipts.append(receipt) }
        }
        guard try await registry.read() == current else { throw DomainValidationError.conflict }
        return receipts.sorted { $0.operationID.uuidString < $1.operationID.uuidString }
    }
    public func retryDeletionCleanup(
        operationID: UUID, expected: NativeLocalRegistryBasis
    ) async throws -> NativeLocalBookDeletionAcceptance {
        let current = try await registry.read()
        guard current.basis == expected, let original = try await registry.deletionReceipt(operationID: operationID)
        else {
            throw DomainValidationError.conflict
        }
        let fileResult = try await files.retryDeletionCleanup(operationID: operationID, expected: expected)
        guard fileResult.receipt == original, fileResult.registry == current else {
            throw DomainValidationError.conflict
        }
        let keyResult = try await deliveries.retire(operationID: operationID, expected: expected)
        guard try await registry.read() == current else { throw DomainValidationError.conflict }
        return .init(
            receipt: original, registry: current,
            cleanup: fileResult.cleanup == .complete && keyResult == .complete ? .complete : .deferred)
    }
}
