public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

public struct NativeDataExportServices: Sendable {
    let preparation: NativeDataDeliveryPreparation
    let verification: any NativeDataDeliveryVerifying
    let deliveryStore: any NativeDeferredDataDeliveryStore
    public init(
        preparation: NativeDataDeliveryPreparation, verification: any NativeDataDeliveryVerifying,
        deliveryStore: any NativeDeferredDataDeliveryStore
    ) {
        self.preparation = preparation; self.verification = verification; self.deliveryStore = deliveryStore
    }
}

@MainActor @Observable
public final class NativeDataExportSession {
    public internal(set) var books: [NativeLocalBook] = []
    public internal(set) var selectedSpaceID: SpaceID?
    public internal(set) var delivery: NativeDataDeliverySnapshot?
    public internal(set) var pending: [NativeDeferredDataDelivery] = []
    public internal(set) var retentionPending = false
    public internal(set) var isBusy = false
    private(set) var isPreparing = false
    public internal(set) var failed = false { didSet { discardFailed = false } }
    private var discardFailed = false
    public internal(set) var platformSaveReported = false
    public internal(set) var byteVerification: NativeDataDeliveryVerification?
    public var canDisclose: Bool { mayDisclose() }
    public var failureExplanationKey: String {
        if discardFailed { return "The deletion did not finish. Try again." }
        if delivery?.state == .delivering {
            return "File delivery is not confirmed. Check the original file before retrying."
        }
        if delivery == nil, let refusal = preparationRefusalKey { return refusal }
        return delivery == nil
            ? "The file could not be prepared. Your records are kept."
            : "Export is blocked. Check access and unlock the app."
    }

    let registry: any NativeLocalDataRegistry
    let access: any NativeSpaceAccessStore
    let resolveSource: @Sendable (SpaceID) async throws -> NativeDataSnapshotBookSource
    let services: NativeDataExportServices
    private let capture: @Sendable ([SpaceID], Date, NativeDataDeliveryFormat) async throws -> NativeDataArchive
    let now: @Sendable () -> Date
    let mayDisclose: @MainActor () -> Bool
    var registryReview: NativeLocalRegistryRead?
    var job: NativeDataDeliveryJob?
    var generation = 0
    var unretained: NativeExportRetention?
    var originalRetentionAbsent = false
    private var preparationRefusalKey: String?
    private var preparationTask: Task<NativePreparedDataDelivery, any Error>?

    public init(
        registry: any NativeLocalDataRegistry, access: any NativeSpaceAccessStore,
        source: @escaping @Sendable (SpaceID) async throws -> NativeDataSnapshotBookSource,
        services: NativeDataExportServices,
        capture: @escaping @Sendable ([SpaceID], Date, NativeDataDeliveryFormat) async throws -> NativeDataArchive,
        now: @escaping @Sendable () -> Date, mayDisclose: @escaping @MainActor () -> Bool
    ) {
        self.registry = registry; self.access = access; resolveSource = source; self.services = services
        self.capture = capture; self.now = now; self.mayDisclose = mayDisclose
    }
    public func load() async {
        guard !isBusy, mayDisclose() else { return }
        do {
            let read = try await registry.read()
            let originals = try await services.deliveryStore.pending()
            guard mayDisclose(), try await registry.read() == read else { throw DomainValidationError.conflict }
            books = read.books; selectedSpaceID = read.selectedSpaceID; pending = originals
            failed = false
        } catch { failed = true }
    }
    public func prepare(format: NativeDataDeliveryFormat, spaceIDs: [SpaceID]) async {
        guard !isBusy, job == nil, unretained == nil, mayDisclose() else { return }
        isBusy = true; isPreparing = true
        preparationRefusalKey = nil
        let ticket = generation
        defer { isBusy = false; isPreparing = false; preparationTask = nil }
        do {
            let current = try await registry.read()
            try requireExport(spaceIDs)
            let archive = try await capture(spaceIDs, now(), format)
            guard ticket == generation else { throw CancellationError() }
            guard archive.books.map({ $0.source.basis.spaceID }) == spaceIDs else {
                throw DomainValidationError.conflict
            }
            let preparation = services.preparation
            let task = Task { @concurrent in try preparation.prepare(archive, format: format) }
            preparationTask = task
            let prepared = try await task.value
            try await requireDisclosure(prepared, registry: current)
            guard ticket == generation, mayDisclose() else { throw CancellationError() }
            unretained = .init(prepared: prepared, registry: current)
            retentionPending = true
            try await retainOriginal()
        } catch {
            failed = !(error is CancellationError)
            preparationRefusalKey = Self.refusalKey(error)
        }
    }
    private static func refusalKey(_ error: any Error) -> String? {
        switch error {
        case NativeBackupProtectionError.tooLarge, NativeDataOperationalProtectionError.tooLarge:
            "This file is too large. Choose fewer spaces or remove attachments."
        case NativeAttachmentFailure.damaged:
            "An attachment is damaged. Remove it from its record, then try again."
        default: nil
        }
    }
    public func cancelPreparation() {
        generation += 1; preparationTask?.cancel()
    }
    public func clearReview() async {
        guard !isBusy, delivery?.state != .delivering, delivery?.state != .unknown,
            delivery?.state != .failed
        else { return }
        generation += 1; job = nil; delivery = nil; registryReview = nil; failed = false
        platformSaveReported = false; byteVerification = nil
        await load()
    }
    public func discard(artifactID: UUID) async {
        guard !isBusy, delivery?.state != .delivering, mayDisclose() else { return }
        isBusy = true
        do {
            try await services.deliveryStore.discard(artifactID: artifactID)
            isBusy = false
            if delivery?.prepared.id == artifactID {
                generation += 1; job = nil; delivery = nil; registryReview = nil
                platformSaveReported = false; byteVerification = nil
            }
            await load()
        } catch {
            isBusy = false; failed = true; discardFailed = true
        }
    }
    public func approveJSON() async {
        guard let job, let delivery, !isBusy, mayDisclose() else { return }
        do {
            try await job.approveReadableDisclosure(operationID: delivery.prepared.id)
            self.delivery = try await job.snapshot(); failed = false
        } catch { failed = true }
    }
    public func confirmRecoveryCode(_ code: NativeBackupRecoveryCode) async {
        guard let job, let delivery, !isBusy, mayDisclose() else { return }
        do {
            try await job.confirmRecoveryCode(code, operationID: delivery.prepared.id)
            self.delivery = try await job.snapshot(); failed = false
        } catch { failed = true }
    }
    public func begin() async -> NativeDataDeliveryAttempt? {
        guard let job, let delivery, let registryReview, !isBusy else { return nil }
        isBusy = true
        let ticket = generation
        defer { isBusy = false }
        do {
            try await requireDisclosure(delivery.prepared, registry: registryReview)
            guard ticket == generation, mayDisclose() else { throw CancellationError() }
            let state = try await job.snapshot().state
            if state == .failed || state == .unknown || state == .cancelled {
                try await job.retry(operationID: delivery.prepared.id)
            }
            guard mayDisclose() else { throw CancellationError() }
            let attempt = try await job.begin(operationID: delivery.prepared.id)
            do {
                self.delivery = try await job.snapshot()
                try await requireDisclosure(delivery.prepared, registry: registryReview)
                guard ticket == generation else { throw CancellationError() }
                try Task.checkCancellation()
            } catch {
                try await job.record(.cancelled, operationID: attempt.artifactID, attemptID: attempt.id)
                self.delivery = try await job.snapshot()
                throw error
            }
            failed = false
            platformSaveReported = false; byteVerification = nil
            return attempt
        } catch { failed = true; return nil }
    }
    @discardableResult
    public func finish(_ attempt: NativeDataDeliveryAttempt, destination: URL) async -> Bool {
        guard delivery?.prepared.id == attempt.artifactID else { return false }
        var result = NativeDataDeliveryVerification.unavailable
        if mayDisclose() {
            let verification = services.verification
            do {
                try Task.checkCancellation()
                let task = Task { @concurrent in
                    try verification.verify(bytes: attempt.bytes, atURL: destination)
                }
                result = try await withTaskCancellationHandler {
                    try await task.value
                } onCancel: {
                    task.cancel()
                }
                try Task.checkCancellation()
            } catch { result = .unavailable }
            if !mayDisclose() { result = .unavailable }
        }
        let accepted = await finish(attempt, outcome: result == .matches ? .complete : .unknown)
        if accepted { platformSaveReported = true; byteVerification = result }
        return accepted
    }
    @discardableResult
    public func finish(_ attempt: NativeDataDeliveryAttempt, outcome: NativeDataDeliveryOutcome) async -> Bool {
        guard let job, delivery?.prepared.id == attempt.artifactID else { return false }
        do {
            try await job.record(outcome, operationID: attempt.artifactID, attemptID: attempt.id)
            delivery = try await job.snapshot(); failed = false
            return true
        } catch { failed = true; return false }
    }
}

extension NativeDataExportSession {
    func requireDisclosure(
        _ prepared: NativePreparedDataDelivery, registry expected: NativeLocalRegistryRead
    ) async throws {
        guard mayDisclose() else {
            throw DomainValidationError.conflict
        }
        let current = try await registry.read()
        guard current == expected, mayDisclose() else { throw DomainValidationError.conflict }
        for snapshot in prepared.archive.books {
            let basis = snapshot.source.basis
            guard let descriptor = current.books.first(where: { $0.spaceID == basis.spaceID }),
                descriptor.storeID == basis.storeID, current.basis.principal == basis.principal
            else {
                throw DomainValidationError.scopeMismatch
            }
            let source = try await resolveSource(basis.spaceID)
            guard source.spaceID == basis.spaceID, mayDisclose() else { throw DomainValidationError.scopeMismatch }
            let read = try await source.repository.read(spaceID: basis.spaceID)
            guard mayDisclose(), read.basis.spaceID == basis.spaceID, read.basis.storeID == basis.storeID,
                read.basis.principal == basis.principal, read.basis.accessRevision == basis.accessRevision,
                read.basis.storeGeneration >= basis.storeGeneration
            else { throw DomainValidationError.conflict }
        }
        guard try await registry.read() == current, mayDisclose() else { throw DomainValidationError.conflict }
        try requireExport(prepared.archive.books.map { $0.source.basis.spaceID })
    }

    private func requireExport(_ books: [SpaceID]) throws {
        for id in books {
            try access.require(.export, spaceID: id, at: now())
        }
    }
}
