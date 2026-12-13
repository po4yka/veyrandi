public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

public enum NativeAnalysisSessionFailure: Equatable, Sendable {
    case sourceUnavailable, historyUnavailable, request(NativeAnalysisFailure)
}

@MainActor
@Observable
public final class NativeAnalysisSession {
    public private(set) var readiness: NativeAnalysisReadiness?
    public private(set) var history: [NativeAnalysisRecord] = []
    public private(set) var prepared: NativeAnalysisPrepared?
    public private(set) var pricing: NativeAIPricing?
    public private(set) var delivery: NativeAnalysisDelivery?
    public private(set) var failure: NativeAnalysisSessionFailure?
    public private(set) var isLoading = false
    public private(set) var isRunning = false
    public private(set) var stopRequested = false
    public private(set) var provisional: [String] = []
    public private(set) var attempt = 1
    public private(set) var thread: EntityID<AIConversation>?
    public private(set) var threadRestarted = false
    public private(set) var reviewsBeforeSending = true
    private var approval: NativeAnalysisApproval?
    private let service: NativeAnalysisService
    private var active: Task<NativeAnalysisDelivery, any Error>?
    private var scope: SpaceID?
    private(set) var language: NativeAnalysisLanguage?

    private let now: @Sendable () -> Date

    public init(service: NativeAnalysisService, now: @escaping @Sendable () -> Date) {
        self.service = service
        self.now = now
    }

    @discardableResult
    public func load(spaceID: SpaceID, language: NativeAnalysisLanguage) async -> Bool {
        guard !isLoading, !isRunning else { return false }
        isLoading = true
        defer { isLoading = false }
        if scope != spaceID || self.language != language {
            prepared = nil; pricing = nil; delivery = nil; failure = nil; attempt = 1
            thread = nil; threadRestarted = false; approval = nil
            if scope != spaceID { history = [] }
            scope = spaceID; self.language = language
        }
        readiness = await service.readiness(language: language)
        reviewsBeforeSending = await service.reviewsBeforeSending()
        if let prepared, !isCurrentRoute(prepared.model) { self.prepared = nil; pricing = nil }
        do {
            history = try await service.records(spaceID: spaceID); failure = nil
            drawnProvenance.formUnion(history.map(\.prepared.request.run.id))
            return true
        } catch {
            history = []; failure = .historyUnavailable; return false
        }
    }

    @discardableResult
    public func review(
        _ request: NativeAccountAnalysisRequest, disclosure: NativeAnalysisAccountDisclosure
    ) async -> Bool {
        guard !isLoading, !isRunning, request.run.metadata.spaceID == scope,
            disclosure.basis.spaceID == scope, disclosure.basis.principal == request.authorization.consent.owner,
            disclosure.permits(request.selectedUnits)
        else { return false }
        isLoading = true
        defer { isLoading = false }
        prepared = nil; delivery = nil; pricing = nil
        do {
            let candidate = try await service.prepare(request)
            guard candidate.source == disclosure.basis else {
                failure = .request(sourceFailure(expected: disclosure.basis, current: candidate.source))
                return false
            }
            pricing = await service.pricing(for: candidate.model)
            prepared = candidate; failure = nil; return true
        } catch {
            failure = .request(error as? NativeAnalysisFailure ?? .accessChanged); return false
        }
    }

    @discardableResult
    public func performReviewed(disclosure: NativeAnalysisAccountDisclosure) async -> Bool {
        guard let prepared, !isLoading, !isRunning else { return false }
        guard disclosure.basis == prepared.source else {
            failure = .request(sourceFailure(expected: prepared.source, current: disclosure.basis))
            return false
        }
        guard disclosure.permits(prepared.request.selectedUnits) else { return false }
        isRunning = true; stopRequested = false; failure = nil; delivery = nil
        thread = prepared.request.run.conversation.id
        if let sent = NativeAnalysisApproval(prepared, pricing: pricing) { approval = sent }
        defer { isRunning = false; stopRequested = false; active = nil; provisional = [] }
        let task = Task { [service] in
            try await service.perform(prepared) { step in await self.showProvisional(step) }
        }
        active = task
        do {
            delivery = try await task.value
            if case .withheld = delivery { self.prepared = nil; self.pricing = nil; history = [] }
            if case .saved = delivery {
                await refreshHistory(spaceID: prepared.source.spaceID, runID: prepared.request.run.id)
            }
            return true
        } catch {
            let reason =
                error is CancellationError ? .cancelled : (error as? NativeAnalysisFailure ?? .generationFailed)
            failure = .request(reason)
            if reason == .cancelled { self.prepared = nil; pricing = nil }
            await refreshHistory(spaceID: prepared.source.spaceID, runID: prepared.request.run.id)
            return false
        }
    }

    private func showProvisional(_ step: [String]) {
        if isRunning, !stopRequested { provisional = step }
    }

    @ObservationIgnored private var drawnProvenance: Set<EntityID<AnalysisRun>> = []

    public var turns: [NativeAnalysisRecord] {
        guard let thread else { return [] }
        var rows = history.filter { $0.prepared.request.run.conversation.id == thread }
        if case .historyUnsaved(let record, _) = delivery, record.prepared.request.run.conversation.id == thread,
            !rows.contains(where: { $0.prepared.request.run.id == record.prepared.request.run.id })
        {
            rows.append(record)
        }
        return rows.sorted { $0.prepared.capturedAt < $1.prepared.capturedAt }
    }

    @ObservationIgnored private var asking = false

    @discardableResult
    public func ask(
        disclosure: NativeAnalysisAccountDisclosure, retrying: Bool = false,
        request: (EntityID<AIConversation>?) throws -> NativeAccountAnalysisRequest
    ) async -> Bool {
        guard !asking, !isLoading, !isRunning else { return false }
        asking = true
        defer { asking = false }
        threadRestarted = false
        attempt = retrying ? attempt + 1 : 1
        reviewsBeforeSending = await service.reviewsBeforeSending()
        do {
            if await review(try request(thread), disclosure: disclosure) { return true }
            guard failure == .request(.threadChanged) else { return false }
            thread = nil
            threadRestarted = true
            return await review(try request(nil), disclosure: disclosure)
        } catch {
            failure = .request(error as? NativeAnalysisFailure ?? .invalidScope)
            return false
        }
    }

    public func startNewThread() {
        guard !isRunning, !isLoading else { return }
        clearReview()
        thread = nil; threadRestarted = false
    }

    public var recovery: NativeAnalysisRecovery? {
        if case .request(let reason) = failure { return reason.recovery(attempt: attempt) }
        guard case .saved(let record, _) = delivery, let action = record.failure?.recovery(attempt: attempt) else {
            return nil
        }
        return action == .tryAgain && !isCurrentRoute(record.prepared.model) ? .reviewAgain : action
    }

    public var retainedRequest: NativeAccountAnalysisRequest? {
        if case .saved(let record, _) = delivery, record.failure != nil { return record.prepared.request }
        return prepared?.request
    }

    private func isCurrentRoute(_ model: NativeAnalysisModelInfo) -> Bool {
        if case .available(let current) = readiness { current.sameRoute(as: model) } else { false }
    }

    public var recoveryReturnsToContext: Bool { recovery == .reviewAgain || recovery == .changeContext }

    public func historyRecord(runID: EntityID<AnalysisRun>) async -> NativeAnalysisDelivery {
        guard let scope else { return .withheld(runID, .accessChanged) }
        do { return try await service.openRecord(runID: runID, spaceID: scope) } catch {
            return .withheld(runID, .accessChanged)
        }
    }

    public private(set) var trashed: [NativeTrashedAnalysisRun] = []

    public func cancel() {
        guard isRunning else { return }
        stopRequested = true; active?.cancel()
        if let id = prepared?.request.run.id { Task { await service.cancel(runID: id) } }
    }

    @discardableResult
    public func beginNewRequest() -> Bool {
        guard canBeginNewRequest else { return false }
        clearReview()
        return true
    }

    public var canBeginNewRequest: Bool {
        guard !isLoading, !isRunning, case .saved = delivery else { return false }
        return true
    }

    public func clearReview() {
        guard !isRunning, !isLoading else { return }
        prepared = nil; pricing = nil; delivery = nil; failure = nil; attempt = 1
    }

    @discardableResult
    public func retryHistory() async -> Bool {
        guard case .historyUnsaved(let record, _) = delivery, !isLoading, !isRunning else { return false }
        isLoading = true
        defer { isLoading = false }
        do {
            delivery = try await service.retainHistory(record)
            failure = nil
            await refreshHistory(spaceID: record.prepared.source.spaceID, runID: record.prepared.request.run.id)
            return true
        } catch { failure = .historyUnavailable; return false }
    }

}

extension NativeAnalysisSession {
    private func sourceFailure(
        expected: CalculationReadBasis, current: CalculationReadBasis
    ) -> NativeAnalysisFailure {
        guard expected.spaceID == current.spaceID, expected.principal == current.principal,
            expected.storeID == current.storeID, expected.accessRevision == current.accessRevision
        else { return .accessChanged }
        return .staleReview
    }

    public func loadTrash() async {
        guard let scope else { return }
        do {
            trashed = try await service.trashed(spaceID: scope, at: now())
        } catch {
            trashed = []
            failure = .historyUnavailable
        }
    }

    @discardableResult
    public func trash(runID: EntityID<AnalysisRun>) async -> Bool {
        guard let scope, !isRunning else { return false }
        do { try await service.trash(runID: runID, spaceID: scope, at: now()) } catch { return false }
        if case .saved(let record, _) = delivery, record.prepared.request.run.id == runID { delivery = nil }
        await reloadHistory(spaceID: scope)
        await loadTrash()
        return true
    }

    @discardableResult
    public func restore(runID: EntityID<AnalysisRun>) async -> Bool {
        guard let scope else { return false }
        do { try await service.restore(runID: runID, spaceID: scope, at: now()) } catch { return false }
        await reloadHistory(spaceID: scope)
        await loadTrash()
        return true
    }

    fileprivate func reloadHistory(spaceID: SpaceID) async {
        do {
            history = try await service.records(spaceID: spaceID)
        } catch {
            history = []
            failure = .historyUnavailable
        }
    }

    fileprivate func refreshHistory(spaceID: SpaceID, runID: EntityID<AnalysisRun>) async {
        do {
            history = try await service.records(spaceID: spaceID)
            if case .saved = delivery {
                delivery = try await service.openRecord(runID: runID, spaceID: spaceID)
                if case .withheld = delivery { prepared = nil; pricing = nil }
            }
        } catch {
            history = []
            if case .saved = delivery { delivery = .withheld(runID, .accessChanged); prepared = nil; pricing = nil }
        }
    }
}

extension NativeAnalysisSession {
    public var needsReview: Bool {
        guard let prepared else { return false }
        return NativeAnalysisApproval.needsReview(
            prepared, pricing: pricing, reviewsBeforeSending: reviewsBeforeSending, approval: approval)
    }

    func markProvenanceDrawn(_ runID: EntityID<AnalysisRun>) -> Bool { drawnProvenance.insert(runID).inserted }

    public var runCount: Int { history.count }
}
