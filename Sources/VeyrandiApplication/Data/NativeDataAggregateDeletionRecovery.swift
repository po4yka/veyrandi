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
    /// The device AI preferences keep review policies by space. Nil leaves them alone.
    let aiPreferences: (any NativeAIPreferencesStore)?
    public init(
        registry: any NativeLocalDataRegistry, files: any NativeLocalDeletionRecoveryStore,
        deliveries: any NativeDeferredDeliveryRetiring, aiPreferences: (any NativeAIPreferencesStore)? = nil
    ) {
        self.registry = registry; self.files = files; self.deliveries = deliveries
        self.aiPreferences = aiPreferences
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
        let reviews = await removeReviewPolicies(of: accepted.receipt.deletedSpaceID)
        guard try await registry.read() == current else { throw DomainValidationError.conflict }
        return .init(
            receipt: accepted.receipt, registry: current,
            cleanup: !pendingFiles.contains(accepted.receipt) && keys == .complete && reviews ? .complete : .deferred)
    }
    /// Removes the AI review policies of a deleted space. False asks for a retry; the removal can repeat.
    private func removeReviewPolicies(of spaceID: SpaceID) async -> Bool {
        guard let aiPreferences else { return true }
        do {
            var preferences = try await aiPreferences.read()
            guard preferences.reviews.contains(where: { $0.spaceID == spaceID }) else { return true }
            preferences.reviews.removeAll { $0.spaceID == spaceID }
            _ = try await aiPreferences.save(preferences, expectedRevision: preferences.revision)
            return true
        } catch { return false }
    }
    public func pendingDeletionCleanup() async throws -> [NativeLocalBookDeletionReceipt] {
        let current = try await registry.read()
        var receipts = try await files.pendingDeletionCleanup()
        for operation in try await deliveries.pendingKeyCleanup() {
            // A key cleanup without its deletion receipt has no retry here. It must not hide the cleanups that
            // have a receipt, so it is left out of the list.
            guard let receipt = try await registry.deletionReceipt(operationID: operation) else { continue }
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
        let reviews = await removeReviewPolicies(of: original.deletedSpaceID)
        guard try await registry.read() == current else { throw DomainValidationError.conflict }
        return .init(
            receipt: original, registry: current,
            cleanup: fileResult.cleanup == .complete && keyResult == .complete && reviews ? .complete : .deferred)
    }
}
