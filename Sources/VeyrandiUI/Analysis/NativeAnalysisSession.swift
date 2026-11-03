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
    /// The dated prices of the reviewed cloud model, for the estimate in the review.
    public private(set) var pricing: NativeAIPricing?
    public private(set) var delivery: NativeAnalysisDelivery?
    public private(set) var failure: NativeAnalysisSessionFailure?
    public private(set) var isLoading = false
    public private(set) var isRunning = false
    public private(set) var stopRequested = false
    private let service: NativeAnalysisService
    private var active: Task<NativeAnalysisDelivery, any Error>?
    private var scope: SpaceID?
    /// The language of the last load; Ask AI keeps it while this session lives.
    private(set) var language: NativeAnalysisLanguage?

    public init(service: NativeAnalysisService) { self.service = service }

    @discardableResult
    public func load(spaceID: SpaceID, language: NativeAnalysisLanguage) async -> Bool {
        guard !isLoading, !isRunning else { return false }
        isLoading = true
        defer { isLoading = false }
        if scope != spaceID || self.language != language {
            prepared = nil; pricing = nil; delivery = nil; failure = nil
            if scope != spaceID { history = [] }
            scope = spaceID; self.language = language
        }
        readiness = await service.readiness(language: language)
        do { history = try await service.records(spaceID: spaceID); failure = nil; return true } catch {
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
        defer { isRunning = false; stopRequested = false; active = nil }
        let task = Task { try await service.perform(prepared) }
        active = task
        do {
            delivery = try await task.value
            if case .withheld = delivery { self.prepared = nil; self.pricing = nil; history = [] }
            if case .saved = delivery {
                await refreshHistory(spaceID: prepared.source.spaceID, runID: prepared.request.run.id)
            }
            return true
        } catch {
            failure = .request(
                error is CancellationError ? .cancelled : (error as? NativeAnalysisFailure ?? .generationFailed))
            await refreshHistory(spaceID: prepared.source.spaceID, runID: prepared.request.run.id)
            return false
        }
    }

    public func historyRecord(runID: EntityID<AnalysisRun>) async -> NativeAnalysisDelivery {
        guard let scope else { return .withheld(runID, .accessChanged) }
        do { return try await service.openRecord(runID: runID, spaceID: scope) } catch {
            return .withheld(runID, .accessChanged)
        }
    }

    public func cancel() {
        guard isRunning else { return }
        stopRequested = true; active?.cancel()
        if let id = prepared?.request.run.id { Task { await service.cancel(runID: id) } }
    }

    /// Explicitly starts another review without replaying a retained request.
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
        prepared = nil; pricing = nil; delivery = nil; failure = nil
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

    private func sourceFailure(
        expected: CalculationReadBasis, current: CalculationReadBasis
    ) -> NativeAnalysisFailure {
        guard expected.spaceID == current.spaceID, expected.principal == current.principal,
            expected.storeID == current.storeID, expected.accessRevision == current.accessRevision
        else { return .accessChanged }
        return .staleReview
    }

    private func refreshHistory(spaceID: SpaceID, runID: EntityID<AnalysisRun>) async {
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
