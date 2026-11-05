public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

public struct NativeDataDeletionServices: Sendable {
    let registry: any NativeLocalDataRegistry
    let cleanup: any NativeLocalDeletionRecoveryStore & NativeDataDeletionCompleting
    let source: @Sendable (SpaceID) async throws -> FinancialEngineRead
    /// Nil for the example book and isolated stores, which never sync.
    let copies: NativeSyncCopyDeletionService?
    public init(
        registry: any NativeLocalDataRegistry,
        cleanup: any NativeLocalDeletionRecoveryStore & NativeDataDeletionCompleting,
        source: @escaping @Sendable (SpaceID) async throws -> FinancialEngineRead,
        copies: NativeSyncCopyDeletionService? = nil
    ) { self.registry = registry; self.cleanup = cleanup; self.source = source; self.copies = copies }
}

@MainActor @Observable
public final class NativeDataDeletionSession {
    public private(set) var value: NativeLocalRegistryRead?
    public private(set) var review: NativeReviewedLocalBookDeletion?
    public private(set) var accepted: NativeLocalBookDeletionAcceptance?
    public private(set) var pendingCleanup: [NativeLocalBookDeletionReceipt] = []
    /// The person's choice in the review. It starts on when sync is on for the space.
    public var deletesCloudCopy = false
    /// The latest copies result, and unsettled copies of earlier deletions.
    public private(set) var copyResult: NativeSyncCopyDeletion?
    public private(set) var pendingCopies: [NativeSyncCopyDeletion] = []
    public private(set) var isBusy = false
    public private(set) var failed = false
    public private(set) var unknown = false
    let services: NativeDataDeletionServices
    let mayDisclose: @MainActor () -> Bool
    let onRetired: @MainActor (NativeLocalRegistryRead) async -> Void
    let onContinue: @MainActor (NativeLocalRegistryRead) async -> Void
    private var retiredOperation: UUID?
    private var originalReceiptAbsent = false
    public init(
        services: NativeDataDeletionServices, mayDisclose: @escaping @MainActor () -> Bool,
        onRetired: @escaping @MainActor (NativeLocalRegistryRead) async -> Void,
        onContinue: @escaping @MainActor (NativeLocalRegistryRead) async -> Void
    ) {
        self.services = services; self.mayDisclose = mayDisclose
        self.onRetired = onRetired; self.onContinue = onContinue
    }
    public var canDisclose: Bool { mayDisclose() }
    public var canReachCloudCopy: Bool { services.copies != nil }
    public var hasUnacknowledgedResult: Bool { accepted != nil }
    public var hasPendingResult: Bool { unknown || accepted != nil }
    public func retryOriginalDeletion() async -> Bool {
        guard unknown, !isBusy, mayDisclose() else { return false }
        await checkOriginalResult()
        if accepted != nil { return true }
        guard originalReceiptAbsent, unknown, mayDisclose() else { return false }
        return await accept()
    }
    public func cancelReview() {
        guard !isBusy, !unknown, accepted == nil else { return }
        review = nil; failed = false
    }
    public func load() async {
        guard !isBusy, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let current = try await services.registry.read()
            let pending = try await services.cleanup.pendingDeletionCleanup()
            let copies = try? await resumeCopies(current)
            guard mayDisclose() else { throw CancellationError() }
            value = current; pendingCleanup = pending; pendingCopies = copies ?? pendingCopies; failed = copies == nil
        } catch { failed = true }
    }
    public func prepare(replacementSpaceID: SpaceID?) async {
        guard !isBusy, review == nil, accepted == nil, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let current = try await services.registry.read()
            guard let selected = current.selectedSpaceID, mayDisclose() else { throw CancellationError() }
            let source = try await services.source(selected)
            guard source.basis.spaceID == selected, mayDisclose() else { throw CancellationError() }
            let prepared = try await services.registry.prepareDeletion(
                source: source.basis, replacementSpaceID: replacementSpaceID)
            let syncIsOn = await services.copies?.syncIsOn(spaceID: selected) ?? false
            guard prepared.registry == current, prepared.source == source.basis, mayDisclose() else {
                throw DomainValidationError.conflict
            }
            value = current; review = prepared; failed = false; unknown = false
            deletesCloudCopy = syncIsOn; copyResult = nil
        } catch { failed = true }
    }

}

@MainActor
extension NativeDataDeletionSession {
    public func accept() async -> Bool {
        guard !isBusy, let review, accepted == nil, mayDisclose() else { return false }
        isBusy = true
        defer { isBusy = false }
        var dispatched = false
        do {
            let current = try await services.registry.read()
            try requireIdentity(current, original: review.registry)
            guard current == review.registry, mayDisclose() else { throw DomainValidationError.conflict }
            let source = try await services.source(review.source.spaceID)
            guard source.basis == review.source, mayDisclose() else { throw DomainValidationError.conflict }
            // The scope is durable first, so an interruption after the local deletion cannot lose the iCloud copy.
            copyResult = try await services.copies?.begin(
                operationID: review.operationID, spaceID: review.source.spaceID,
                spaceName: review.registry.books.first { $0.spaceID == review.source.spaceID }?.name ?? "",
                deleteCloudCopy: deletesCloudCopy)
            dispatched = true
            let result = try await services.registry.delete(review, at: Date())
            try requireReceipt(result.receipt, review: review)
            try requireIdentity(result.registry, original: review.registry)
            // Retirement is visible immediately. Completeness waits for every cleanup domain.
            await publish(.init(receipt: result.receipt, registry: result.registry, cleanup: .deferred))
            let cleanup = try await completedCleanup(result)
            if let cleanup { await publish(cleanup) }
            await deleteCloudCopy(result.receipt)
            if cleanup == nil { failed = true }
            return cleanup != nil
        } catch {
            failed = true; unknown = dispatched && accepted == nil
            if !dispatched { try? await services.copies?.cancel(operationID: review.operationID); copyResult = nil }
            return false
        }
    }
    public func checkOriginalResult() async {
        originalReceiptAbsent = false
        guard !isBusy, let review, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let current = try await services.registry.read()
            try requireIdentity(current, original: review.registry)
            guard mayDisclose() else { throw CancellationError() }
            guard let receipt = try await services.registry.deletionReceipt(operationID: review.operationID) else {
                originalReceiptAbsent = true; failed = true; return
            }
            try requireReceipt(receipt, review: review)
            let pending = try await services.cleanup.pendingDeletionCleanup()
            guard mayDisclose() else { throw CancellationError() }
            pendingCleanup = pending
            await publish(
                .init(
                    receipt: receipt, registry: current,
                    cleanup: pending.contains(where: { $0.operationID == receipt.operationID }) ? .deferred : .complete)
            )
            await deleteCloudCopy(receipt)
        } catch { failed = true }
    }
    public func retryCleanup(operationID: UUID) async -> Bool {
        guard !isBusy, mayDisclose() else { return false }
        isBusy = true
        defer { isBusy = false }
        do {
            let current = try await services.registry.read()
            guard let original = pendingCleanup.first(where: { $0.operationID == operationID }),
                let receipt = try await services.registry.deletionReceipt(operationID: operationID),
                receipt == original, mayDisclose()
            else { throw DomainValidationError.conflict }
            if let value { try requireIdentity(current, original: value) }
            let result = try await services.cleanup.retryDeletionCleanup(
                operationID: operationID, expected: current.basis)
            guard result.receipt == original else { throw DomainValidationError.conflict }
            try requireIdentity(result.registry, original: current)
            await publish(result)
            return result.cleanup == .complete
        } catch { failed = true; return false }
    }
    /// Sends the original deletion again. An unknown outcome stays until `checkCloudCopy`.
    public func retryCloudCopy(operationID: UUID) async {
        guard !isBusy, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        guard let receipt = await copyReceipt(operationID: operationID) else { return }
        await deleteCloudCopy(receipt)
    }
    /// Reads iCloud for an unknown outcome. It sends no new delete request.
    public func checkCloudCopy(operationID: UUID) async {
        guard !isBusy, mayDisclose(), let copies = services.copies else { return }
        isBusy = true
        defer { isBusy = false }
        guard let receipt = await copyReceipt(operationID: operationID) else { return }
        failed = false
        do { try await present(copies.checkCloudCopy(receipt)) } catch { failed = true }
    }
    public func acknowledgeResult() async {
        guard !isBusy, let accepted, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let current = try await services.registry.read()
            guard current == accepted.registry, mayDisclose() else { throw DomainValidationError.conflict }
            await onContinue(current)
            self.accepted = nil; copyResult = copyResult?.isSettled == true ? nil : copyResult; failed = false
        } catch { failed = true }
    }
    /// A cleanup failure must not stop the iCloud step of a deletion that is already saved.
    private func completedCleanup(
        _ result: NativeLocalBookDeletionAcceptance
    ) async throws -> NativeLocalBookDeletionAcceptance? {
        guard let cleanup = try? await services.cleanup.completeDeletion(result) else { return nil }
        guard cleanup.receipt == result.receipt, cleanup.registry == result.registry else {
            throw DomainValidationError.conflict
        }
        return cleanup
    }
    private func deleteCloudCopy(_ receipt: NativeLocalBookDeletionReceipt) async {
        guard let copies = services.copies else { return }
        do { try await present(copies.deleteCloudCopy(receipt)) } catch {
            // The saved record is the honest state: an unsaved result reads as unknown, not as not deleted.
            failed = true
            pendingCopies = (try? await copies.pending()) ?? pendingCopies
            copyResult = pendingCopies.first { $0.operationID == receipt.operationID } ?? copyResult
        }
    }
    private func present(_ result: NativeSyncCopyDeletion?) async throws {
        copyResult = result
        pendingCopies = try await services.copies?.pending() ?? []
    }
    /// Only a saved local receipt and a space that this device no longer holds can reach iCloud.
    private func copyReceipt(operationID: UUID) async -> NativeLocalBookDeletionReceipt? {
        guard let receipt = try? await services.registry.deletionReceipt(operationID: operationID),
            let current = try? await services.registry.read(),
            !current.books.contains(where: { $0.spaceID == receipt.deletedSpaceID })
        else { failed = true; return nil }
        return receipt
    }
    /// A record without a receipt belongs to a deletion that never landed, and a space that is back on this device
    /// was joined again on purpose, so neither reaches anything. Any other record continues its local cleanup;
    /// iCloud waits for an explicit retry.
    private func resumeCopies(_ current: NativeLocalRegistryRead) async throws -> [NativeSyncCopyDeletion] {
        guard let copies = services.copies else { return [] }
        for deletion in try await copies.pending() where review?.operationID != deletion.operationID {
            let isBack = current.books.contains { $0.spaceID == deletion.spaceID }
            if !isBack, let receipt = try await services.registry.deletionReceipt(operationID: deletion.operationID) {
                _ = try await copies.retireLocalSync(receipt)
            } else {
                try await copies.cancel(operationID: deletion.operationID)
            }
        }
        return try await copies.pending()
    }
    private func requireIdentity(_ current: NativeLocalRegistryRead, original: NativeLocalRegistryRead) throws {
        guard current.basis.storeID == original.basis.storeID, current.basis.principal == original.basis.principal
        else {
            throw DomainValidationError.conflict
        }
    }
    private func requireReceipt(
        _ receipt: NativeLocalBookDeletionReceipt, review: NativeReviewedLocalBookDeletion
    ) throws {
        guard receipt.operationID == review.operationID, receipt.deletedSpaceID == review.source.spaceID,
            receipt.deletedStoreID == review.source.storeID, receipt.replacementSpaceID == review.replacement?.spaceID
        else { throw DomainValidationError.conflict }
    }
    private func publish(_ result: NativeLocalBookDeletionAcceptance) async {
        accepted = result; value = result.registry; review = nil; failed = false; unknown = false
        pendingCleanup.removeAll { $0.operationID == result.receipt.operationID }
        if result.cleanup == .deferred { pendingCleanup.append(result.receipt) }
        if retiredOperation != result.receipt.operationID {
            retiredOperation = result.receipt.operationID
            await onRetired(result.registry)
        }
    }
}
