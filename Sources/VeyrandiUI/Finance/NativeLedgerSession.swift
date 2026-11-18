public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// Main-actor presentation of one durable book. A view never publishes an optimistic ledger.
@MainActor @Observable
public final class NativeLedgerSession {
    public enum Failure: Hashable, Sendable {
        case open, save, conflict, unknownOutcome
    }
    public enum ReviewAbandonment: Hashable, Sendable { case discarded, saved, blocked }
    /// What caused the latest change of the book. DESIGN.md plays some effects only after a person's save.
    public enum ChangeOrigin: Hashable, Sendable { case save, importFile, reload }

    public let spaceID: SpaceID
    public let deviceID: UUID
    public let draftStore: any NativeEntryDraftStore
    public let planningDraftStore: any NativePlanningDraftStore
    public let entryDefaultsStore: any NativeEntryDefaultsStore
    public private(set) var financialRead: FinancialEngineRead?
    public var book: LedgerBook? { financialRead?.ledger }
    public private(set) var isLoading = false
    public private(set) var isSaving = false
    public private(set) var failure: Failure?
    /// The last failed save ran out of device storage. The failure stays `.save`; this names the cause.
    public private(set) var storageFull = false
    public private(set) var lastChange: ChangeOrigin = .reload
    public private(set) var lastChangeAt = Date.distantPast
    /// True only right after a person's save, so a later rate change or sync does not count as that save.
    public var justSaved: Bool { lastChange == .save && Date().timeIntervalSince(lastChangeAt) < 5 }
    public private(set) var pendingReviews: [NativeReviewedLedgerCommand] = []
    public private(set) var reviewStorageUnavailable = false
    /// Accepted local records that iCloud has not acknowledged yet. Empty while sync is off.
    public private(set) var waitingToSync: Set<EntityID<LedgerEvent>> = []
    private let repository: any LedgerRepository
    private let executor: any NativeReviewedCommandExecutor
    private let reviewStore: any NativeLedgerCommandReviewStore
    @ObservationIgnored private var loadWaiters: [CheckedContinuation<Void, Never>] = []

    /// Set by iCloud sync after each status read; records outside the set show no marker.
    public func setWaitingToSync(_ ids: Set<EntityID<LedgerEvent>>) { waitingToSync = ids }

    public init(
        repository: any LedgerRepository, draftStore: any NativeEntryDraftStore,
        entryDefaultsStore: any NativeEntryDefaultsStore, reviewStore: any NativeLedgerCommandReviewStore,
        planningDraftStore: any NativePlanningDraftStore, executor: any NativeReviewedCommandExecutor,
        spaceID: SpaceID, deviceID: UUID
    ) {
        self.repository = repository
        self.executor = executor
        self.draftStore = draftStore
        self.planningDraftStore = planningDraftStore
        self.entryDefaultsStore = entryDefaultsStore
        self.reviewStore = reviewStore
        self.spaceID = spaceID
        self.deviceID = deviceID
    }

    public func load() async {
        guard !isLoading, !isSaving else { return }
        lastChange = .reload; lastChangeAt = Date()
        isLoading = true
        defer {
            isLoading = false
            let waiters = loadWaiters
            loadWaiters = []
            for waiter in waiters { waiter.resume() }
        }
        do {
            let accepted = try await repository.read(spaceID: spaceID)
            try Task.checkCancellation()
            financialRead = accepted
            failure = nil
            await reconcileReviews(accepted)
        } catch is CancellationError {
            // The view that asked is gone. A cancelled read is not a failed open.
        } catch {
            if failure != .unknownOutcome { failure = .open }
        }
    }

    /// A refresh in progress is not a refused save: the save waits for it, then checks its own basis.
    private func waitForLoad() async {
        while isLoading { await withCheckedContinuation { loadWaiters.append($0) } }
    }

    /// `command` is retained by the draft owner, including its identity, across any retry.
    public func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date, origin: ChangeOrigin = .save
    ) async -> Bool {
        await waitForLoad()
        guard !isSaving else { return false }
        lastChange = origin; lastChangeAt = Date()
        isSaving = true
        storageFull = false
        defer { isSaving = false }
        guard financialRead != nil else { failure = .open; return false }
        var retaining = false
        do {
            let source = try await repository.read(spaceID: spaceID)
            guard source.basis.spaceID == expectedBasis.spaceID, source.basis.storeID == expectedBasis.storeID,
                source.basis.principal == expectedBasis.principal,
                source.basis.accessRevision == expectedBasis.accessRevision
            else { throw DomainValidationError.conflict }
            financialRead = source
            if source.ledger.journal.contains(where: { $0.command == command }) {
                await reconcileReviews(source)
                failure = nil
                return true
            }
            retaining = true
            let review = try await retain(command, expectedBasis: expectedBasis, source: source, at: instant)
            retaining = false
            try Task.checkCancellation()
            return await execute(review, at: instant)
        } catch {
            // Only a failed review store call says that the saved reviews cannot be opened.
            if retaining { reviewStorageUnavailable = (error as? DomainValidationError) != .conflict }
            if (error as? DomainValidationError) == .conflict {
                failure = .conflict
            } else if failure != .unknownOutcome {
                failure = .save
                storageFull = NativeStorageFull.matches(error)
            }
            return false
        }
    }

    private func retain(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, source: FinancialEngineRead, at instant: Date
    ) async throws -> NativeReviewedLedgerCommand {
        if let retained = try await reviewStore.lookup(operationID: command.identity.operationID, spaceID: spaceID) {
            guard retained.command == command, retained.basis == expectedBasis,
                retained.basis == source.basis
            else { throw DomainValidationError.conflict }
            if !pendingReviews.contains(where: { $0.operationID == retained.operationID }) {
                pendingReviews.append(retained)
            }
            reviewStorageUnavailable = false
            return retained
        }
        guard source.basis == expectedBasis else { throw DomainValidationError.conflict }
        let review = try NativeReviewedLedgerCommand(command: command, source: source, preparedAt: instant)
        do { try await reviewStore.retain(review) } catch {
            guard try await reviewStore.lookup(operationID: review.operationID, spaceID: spaceID) == review else {
                throw error
            }
        }
        guard try await reviewStore.lookup(operationID: review.operationID, spaceID: spaceID) == review else {
            throw DomainValidationError.conflict
        }
        pendingReviews.append(review)
        reviewStorageUnavailable = false
        return review
    }

    private func execute(_ review: NativeReviewedLedgerCommand, at instant: Date) async -> Bool {
        do {
            let accepted = try await executor.execute(review, at: instant)
            financialRead = accepted.read
            failure = nil; storageFull = false
            await reconcileReviews(accepted.read)
            return true
        } catch {
            // A failed acknowledgement is not proof of a failed save. Resolve the original receipt first.
            do {
                let accepted = try await repository.read(spaceID: spaceID)
                financialRead = accepted
                if review.hasAcceptedReceipt(in: accepted) {
                    failure = nil
                    await reconcileReviews(accepted)
                    return true
                }
                failure = (error as? DomainValidationError) == .conflict ? .conflict : .save
                storageFull = NativeStorageFull.matches(error)
            } catch {
                failure = .unknownOutcome
            }
            return false
        }
    }

    private func reconcileReviews(_ read: FinancialEngineRead) async {
        do {
            let retained = try await reviewStore.read(spaceID: spaceID)
            var unresolved: [NativeReviewedLedgerCommand] = []
            reviewStorageUnavailable = false
            let owned = retained.filter {
                $0.basis.storeID == read.basis.storeID && $0.basis.principal == read.basis.principal
            }
            for review in owned {
                if review.hasAcceptedReceipt(in: read) {
                    do { try await reviewStore.acknowledge(review, accepted: read) } catch {
                        reviewStorageUnavailable = true; unresolved.append(review)
                    }
                } else {
                    unresolved.append(review)
                }
            }
            pendingReviews = unresolved
        } catch { reviewStorageUnavailable = true }
    }
}

extension NativeLedgerSession {
    public func retainReviewedCommand(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) async -> NativeReviewedLedgerCommand? {
        await waitForLoad()
        guard !isSaving else { return nil }
        isSaving = true
        defer { isSaving = false }
        var retaining = false
        do {
            let source = try await repository.read(spaceID: spaceID)
            guard source.basis == expectedBasis else { throw DomainValidationError.conflict }
            retaining = true
            let review = try await retain(command, expectedBasis: expectedBasis, source: source, at: instant)
            retaining = false
            try Task.checkCancellation()
            financialRead = source
            failure = nil
            return review
        } catch {
            if retaining { reviewStorageUnavailable = (error as? DomainValidationError) != .conflict }
            if failure != .unknownOutcome {
                failure = (error as? DomainValidationError) == .conflict ? .conflict : .save
            }
            return nil
        }
    }

    public func abandonReviewedCommand(
        operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis
    ) async -> ReviewAbandonment {
        await waitForLoad()
        guard !isSaving else { return .blocked }
        isSaving = true
        defer { isSaving = false }
        do {
            let accepted = try await executor.abandon(
                operationID: operationID, payloadDigest: payloadDigest, expectedBasis: expectedBasis, at: Date())
            financialRead = accepted.read
            await reconcileReviews(accepted.read)
            failure = nil
            return accepted.disposition == .saved ? .saved : .discarded
        } catch {
            failure = (error as? DomainValidationError) == .conflict ? .conflict : .unknownOutcome
            return .blocked
        }
    }

}
