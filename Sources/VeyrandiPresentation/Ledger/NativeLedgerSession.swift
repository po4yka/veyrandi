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
    private var projection: LedgerProjection?
    public var financialRead: FinancialEngineRead? { projection?.read }
    package var lifeTimeRefunds: NativeLifeTimeRefunds { projection?.refunds ?? .init(events: []) }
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
    private let commands: NativeBookCommands
    private let repository: any LedgerRepository
    private let executor: any NativeReviewedCommandExecutor
    private let reviewStore: any NativeLedgerCommandReviewStore
    @ObservationIgnored private var loadWaiters: [CheckedContinuation<Void, Never>] = []

    public func setWaitingToSync(_ ids: Set<EntityID<LedgerEvent>>) {
        if waitingToSync != ids { waitingToSync = ids }
    }

    public func isWaitingToSync(_ event: EntityID<LedgerEvent>) -> Bool { waitingToSync.contains(event) }

    public func pendingReview(for operationID: UUID) -> NativeReviewedLedgerCommand? {
        pendingReviews.first { $0.operationID == operationID }
    }

    public func instant(_ reference: Date?) -> Date { reference ?? now() }

    package func exportRead() async throws -> FinancialEngineRead {
        let read = try await repository.read(spaceID: spaceID)
        guard financialRead?.basis == read.basis else { throw DomainValidationError.conflict }
        return read
    }

    public init(
        repository: any LedgerRepository, draftStore: any NativeEntryDraftStore,
        entryDefaultsStore: any NativeEntryDefaultsStore, reviewStore: any NativeLedgerCommandReviewStore,
        planningDraftStore: any NativePlanningDraftStore, executor: any NativeReviewedCommandExecutor,
        spaceID: SpaceID, deviceID: UUID, now: @escaping @Sendable () -> Date
    ) {
        commands = .init(repository: repository, reviews: reviewStore, executor: executor)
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

    public func load(_ opened: FinancialEngineRead? = nil) async {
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
            let accepted: FinancialEngineRead
            if let opened { accepted = opened } else { accepted = try await repository.read(spaceID: spaceID) }
            try Task.checkCancellation()
            await install(accepted)
            failure = nil
            await reconcileReviews(accepted)
        } catch is CancellationError {
        } catch {
            if failure != .unknownOutcome { failure = .open }
        }
    }

    public func acceptExternalRead(_ read: FinancialEngineRead) async throws {
        guard !isLoading, !isSaving, read.basis.spaceID == spaceID,
            financialRead?.basis.isSameStoreNotNewer(than: read.basis) != false
        else { throw DomainValidationError.conflict }
        await install(read)
    }

    private func install(_ read: FinancialEngineRead) async {
        guard projection?.read.basis != read.basis else { return }
        projection = await LedgerProjection.make(read)
    }

    private func waitForLoad() async {
        while isLoading { await withCheckedContinuation { loadWaiters.append($0) } }
    }

    public func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date, origin: ChangeOrigin = .save
    ) async -> Bool {
        await waitForLoad()
        guard !isSaving else { failure = .save; return false }
        isSaving = true
        storageFull = false
        defer { isSaving = false }
        guard financialRead != nil else { failure = .open; return false }
        var retaining = false
        do {
            let source = try await commands.source(for: expectedBasis, in: spaceID)
            await install(source)
            if source.ledger.accepted(command) {
                await reconcileReviews(source)
                failure = nil
                return true
            }
            retaining = true
            let review = try await retain(command, expectedBasis: expectedBasis, source: source, at: instant)
            retaining = false
            try Task.checkCancellation()
            let saved = await execute(review, at: instant)
            if saved {
                lastChange = origin
                lastChangeAt = now()
            }
            return saved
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
        let review = try await commands.prepare(command, expectedBasis: expectedBasis, source: source, at: instant)
        if pendingReview(for: review.operationID) == nil {
            pendingReviews.append(review)
        }
        reviewStorageUnavailable = false
        return review
    }

    private func execute(_ review: NativeReviewedLedgerCommand, at instant: Date) async -> Bool {
        switch await commands.commit(review, at: instant) {
        case .accepted(let read):
            await install(read)
            failure = nil
            storageFull = false
            await reconcileReviews(read)
            return true
        case .rejected(let read, let error):
            await install(read)
            failure = (error as? DomainValidationError) == .conflict ? .conflict : .save
            storageFull = NativeStorageFull.matches(error)
        case .changedAuthority:
            failure = .conflict
        case .unknown:
            failure = .unknownOutcome
        }
        return false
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
        guard pendingReview(for: operationID) != nil else { return .discarded }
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
            await install(source)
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
            await install(accepted.read)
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
    public func saveFundedPlan(
        _ plan: NativePlan, revision: Int, funding: NativePlanFundingPrepared, at instant: Date,
        store: any NativeFundedPlanStore
    ) async throws -> NativeLifeBook {
        await waitForLoad()
        guard !isSaving, financialRead?.basis == funding.expectedBasis else { throw DomainValidationError.conflict }
        isSaving = true
        defer { isSaving = false }
        let saved: NativeLifeBook
        do {
            let result = try await store.saveFundedPlan(
                plan, expectedRevision: revision, funding: funding, at: instant)
            await install(result.read)
            saved = result.book
        } catch {
            let read = try await repository.read(spaceID: spaceID)
            await install(read)
            guard read.hasAcceptedReceipt(for: funding.command, from: funding.expectedBasis) else { throw error }
            saved = try await store.read()
        }
        lastChange = .save
        lastChangeAt = now()
        failure = nil
        storageFull = false
        return saved
    }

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

private struct LedgerProjection: Sendable {
    let read: FinancialEngineRead
    let refunds: NativeLifeTimeRefunds

    @concurrent static func make(_ read: FinancialEngineRead) async -> Self {
        .init(read: read, refunds: .init(ledger: read.ledger))
    }
}
