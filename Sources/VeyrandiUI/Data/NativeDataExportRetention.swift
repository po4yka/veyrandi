public import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeExportRetention {
    let prepared: NativePreparedDataDelivery
    let registry: NativeLocalRegistryRead
}

@MainActor
extension NativeDataExportSession {
    public func resume(artifactID: UUID) async {
        guard !isBusy, job == nil, unretained == nil, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            guard let original = try await services.deliveryStore.read(artifactID: artifactID) else {
                throw DomainValidationError.conflict
            }
            let current = try await registry.read()
            try await requireDisclosure(original.prepared, registry: current)
            let resumed = try await NativeDataDeliveryJob.resume(artifactID: artifactID, store: services.deliveryStore)
            let snapshot = try await resumed.snapshot()
            guard mayDisclose(), snapshot.prepared == original.prepared else { throw DomainValidationError.conflict }
            job = resumed; delivery = snapshot; registryReview = current; failed = false
            platformSaveReported = false; byteVerification = nil
        } catch { failed = true }
    }

    public func checkOriginalRetention() async {
        originalRetentionAbsent = false
        guard !isBusy, let original = unretained, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            try await requireDisclosure(original.prepared, registry: original.registry)
            guard let saved = try await services.deliveryStore.read(artifactID: original.prepared.id) else {
                originalRetentionAbsent = true; failed = true; return
            }
            guard saved.prepared == original.prepared, saved.registry == original.registry.basis else {
                throw DomainValidationError.conflict
            }
            let resumed = try await NativeDataDeliveryJob.resume(
                artifactID: original.prepared.id, store: services.deliveryStore)
            try await publishOriginal(resumed, registry: original.registry)
        } catch { failed = true }
    }

    public func retryOriginalRetention() async {
        guard !isBusy, unretained != nil, mayDisclose() else { return }
        await checkOriginalRetention()
        guard unretained != nil, originalRetentionAbsent, !isBusy, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        do { try await retainOriginal() } catch { failed = true }
    }

    public func checkRetainedOriginal() async {
        guard !isBusy, let original = delivery?.prepared, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let current = try await registry.read()
            try await requireDisclosure(original, registry: current)
            let resumed = try await NativeDataDeliveryJob.resume(artifactID: original.id, store: services.deliveryStore)
            let snapshot = try await resumed.snapshot()
            guard mayDisclose(), snapshot.prepared == original else { throw DomainValidationError.conflict }
            job = resumed; delivery = snapshot; registryReview = current; failed = false
        } catch { failed = true }
    }

    func retainOriginal() async throws {
        guard let original = unretained else { throw DomainValidationError.conflict }
        try await requireDisclosure(original.prepared, registry: original.registry)
        let saved = try await NativeDataDeliveryJob.retain(
            prepared: original.prepared,
            registry: original.registry.basis, store: services.deliveryStore)
        try await publishOriginal(saved, registry: original.registry)
    }

    private func publishOriginal(_ saved: NativeDataDeliveryJob, registry: NativeLocalRegistryRead) async throws {
        let snapshot = try await saved.snapshot()
        guard mayDisclose(), let original = unretained, snapshot.prepared == original.prepared else {
            throw DomainValidationError.conflict
        }
        job = saved; registryReview = registry; delivery = snapshot
        unretained = nil; retentionPending = false; failed = false
    }
}
