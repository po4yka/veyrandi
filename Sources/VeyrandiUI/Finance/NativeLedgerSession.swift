public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor @Observable
public final class NativeLedgerSession {
    public enum Failure: Hashable, Sendable {
        case open, save, conflict, unknownOutcome
    }
    public enum ReviewAbandonment: Hashable, Sendable { case discarded, saved, blocked }
    public enum ChangeOrigin: Hashable, Sendable { case save, importFile, reload }

    public let spaceID: SpaceID
    public let deviceID: UUID
    public let draftStore: any NativeEntryDraftStore
    private let planningDraftStore: any NativePlanningDraftStore
    public let entryDefaultsStore: any NativeEntryDefaultsStore
    public let now: @Sendable () -> Date
    public private(set) var financialRead: FinancialEngineRead? {
        didSet { lifeTimeRefunds = NativeLifeTimeRefunds(events: financialRead?.ledger.events ?? []) }
    }
    private(set) var lifeTimeRefunds: NativeLifeTimeRefunds = NativeLifeTimeRefunds(events: [])
    public var book: LedgerBook? { financialRead?.ledger }
    public private(set) var isLoading = false
    public private(set) var isSaving = false
    public private(set) var failure: Failure?
    public private(set) var storageFull = false
    public private(set) var lastChange: ChangeOrigin = .reload
    public private(set) var lastChangeAt = Date.distantPast
    public var justSaved: Bool { lastChange == .save && now().timeIntervalSince(lastChangeAt) < 5 }
    public private(set) var pendingReviews: [NativeReviewedLedgerCommand] = []
    public private(set) var foreignReviews: [NativeReviewedLedgerCommand] = []
    public private(set) var reviewStorageUnavailable = false
    public private(set) var waitingToSync: Set<EntityID<LedgerEvent>> = []
    private let repository: any LedgerRepository
    private let executor: any NativeReviewedCommandExecutor
    private let reviewStore: any NativeLedgerCommandReviewStore
    @ObservationIgnored private var loadWaiters: [CheckedContinuation<Void, Never>] = []

    public func setWaitingToSync(_ ids: Set<EntityID<LedgerEvent>>) { waitingToSync = ids }

    func instant(_ reference: Date?) -> Date { reference ?? now() }

    public init(
        repository: any LedgerRepository, draftStore: any NativeEntryDraftStore,
        entryDefaultsStore: any NativeEntryDefaultsStore, reviewStore: any NativeLedgerCommandReviewStore,
        planningDraftStore: any NativePlanningDraftStore, executor: any NativeReviewedCommandExecutor,
        spaceID: SpaceID, deviceID: UUID, now: @escaping @Sendable () -> Date
    ) {
        self.repository = repository
        self.now = now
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
        lastChange = .reload; lastChangeAt = now()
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
        } catch {
            if failure != .unknownOutcome { failure = .open }
        }
    }

    private func waitForLoad() async {
        while isLoading { await withCheckedContinuation { loadWaiters.append($0) } }
    }

    public func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date, origin: ChangeOrigin = .save
    ) async -> Bool {
        await waitForLoad()
        guard !isSaving else { failure = .save; return false }
        lastChange = origin; lastChangeAt = now()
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
            foreignReviews = retained.filter {
                $0.basis.storeID != read.basis.storeID || $0.basis.principal != read.basis.principal
            }
        } catch { reviewStorageUnavailable = true }
    }
}

extension NativeLedgerSession {
    @discardableResult
    public func releaseUnsaved(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis
    ) async -> ReviewAbandonment {
        let operationID = command.identity.operationID
        guard pendingReviews.contains(where: { $0.operationID == operationID }) else { return .discarded }
        guard failure != .unknownOutcome else { return .blocked }
        let cause = failure
        let outcome = await abandonReviewedCommand(
            operationID: operationID, payloadDigest: command.identity.payloadDigest, expectedBasis: expectedBasis)
        if outcome == .discarded { failure = cause }
        return outcome
    }

    public func commitOnce(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) async -> Bool {
        if await commit(command, expectedBasis: expectedBasis, at: instant) { return true }
        guard await releaseUnsaved(command, expectedBasis: expectedBasis) == .saved else { return false }
        failure = nil
        return true
    }

    public func retainReviewedCommand(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) async -> NativeReviewedLedgerCommand? {
        await waitForLoad()
        guard !isSaving else { failure = .save; return nil }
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
        operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, lostReview: Bool = false
    ) async -> ReviewAbandonment {
        await waitForLoad()
        guard !isSaving else { return .blocked }
        isSaving = true
        defer { isSaving = false }
        do {
            let accepted =
                lostReview
                ? try await executor.cancelLostReview(
                    operationID: operationID, payloadDigest: payloadDigest, expectedBasis: expectedBasis, at: now())
                : try await executor.abandon(
                    operationID: operationID, payloadDigest: payloadDigest, expectedBasis: expectedBasis, at: now())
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

extension NativeLedgerSession {
    public func entryDefaults() async throws -> NativeEntryDefaults { try await entryDefaultsStore.read() }

    public func entryDrafts() async throws -> [NativeEntryDraft] { try await draftStore.read(spaceID: spaceID) }

    public func saveDraft(_ draft: NativeEntryDraft) async throws { try await draftStore.save(draft) }

    public func removeDraft(_ draft: NativeEntryDraft) async throws {
        try await draftStore.remove(id: draft.id, spaceID: draft.spaceID)
    }

    public func planningDrafts() async throws -> [NativePlanningDraft] {
        try await planningDraftStore.read(spaceID: spaceID)
    }

    public func savePlanningDraft(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws
        -> NativePlanningDraft
    {
        try await planningDraftStore.save(draft, expectedRevision: expectedRevision)
    }

    public func discardPlanningDraft(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws {
        try await planningDraftStore.discard(draft, expectedRevision: expectedRevision)
    }
}
