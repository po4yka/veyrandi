import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeAnalysisSessionBehaviorTests {
    @Test("A history read failure empties history and reports it")
    func loadHistoryFailure() async throws {
        let parts = try AnalysisBehaviorParts()
        await parts.history.setFailure(records: true)
        #expect(!(await parts.session.load(spaceID: parts.space, language: .english)))
        #expect(parts.session.failure == .historyUnavailable)
        #expect(parts.session.history.isEmpty)
        #expect(parts.session.readiness != nil)
        await parts.history.setFailure(records: false)
        #expect(await parts.session.load(spaceID: parts.space, language: .english))
        #expect(parts.session.failure == nil)
    }

    @Test("A load or a review cannot start while a load runs")
    func loadWhileLoading() async throws {
        let parts = try AnalysisBehaviorParts()
        await parts.model.pauseNextReadiness()
        let first = Task { await parts.session.load(spaceID: parts.space, language: .english) }
        while await parts.model.readinessCalls == 0 { await Task.yield() }
        #expect(parts.session.isLoading)
        #expect(!(await parts.session.load(spaceID: parts.space, language: .russian)))
        let disclosure = NativeAnalysisAccountDisclosure(read: parts.fixture.read, hidden: false)
        #expect(!(await parts.session.review(parts.fixture.request, disclosure: disclosure)))
        await parts.model.release()
        #expect(await first.value)
        #expect(await parts.model.readinessCalls == 1)
    }

    @Test("A model that is not ready refuses the review with its reason")
    func reviewFailureReason() async throws {
        let parts = try AnalysisBehaviorParts()
        #expect(await parts.session.load(spaceID: parts.space, language: .english))
        await parts.model.setUnavailable(.resourcesNotReady)
        let disclosure = NativeAnalysisAccountDisclosure(read: parts.fixture.read, hidden: false)
        #expect(!(await parts.session.review(parts.fixture.request, disclosure: disclosure)))
        #expect(parts.session.failure == .request(.resourcesNotReady))
        #expect(parts.session.prepared == nil && parts.session.pricing == nil)
        #expect(await parts.model.calls == 0)
    }

    @Test("A question reviews its request, and its saved run becomes the first turn of the thread")
    func askStartsAThreadAndANewThreadClearsIt() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = NativeAnalysisAccountDisclosure(read: parts.fixture.read, hidden: false)
        #expect(await parts.session.load(spaceID: parts.space, language: .english))
        #expect(parts.session.turns.isEmpty)
        let reviewed = await parts.session.ask(disclosure: disclosure) { thread in
            #expect(thread == nil)
            return parts.fixture.request
        }
        #expect(reviewed)
        #expect(await parts.model.calls == 0)
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        #expect(parts.session.turns.map(\.prepared.request.run.id) == [parts.fixture.request.run.id])

        parts.session.startNewThread()
        #expect(parts.session.turns.isEmpty && parts.session.prepared == nil)
    }

    @Test("A question that cannot form a request reports it and sends nothing")
    func askWithAnInvalidRequest() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = NativeAnalysisAccountDisclosure(read: parts.fixture.read, hidden: false)
        #expect(await parts.session.load(spaceID: parts.space, language: .english))
        let reviewed = await parts.session.ask(disclosure: disclosure) { _ in
            throw NativeAnalysisFailure.invalidScope
        }
        #expect(!reviewed)
        #expect(parts.session.failure == .request(.invalidScope))
        #expect(await parts.model.calls == 0)
    }

    @Test("Perform without a review does nothing")
    func performWithoutReview() async throws {
        let parts = try AnalysisBehaviorParts()
        #expect(await parts.session.load(spaceID: parts.space, language: .english))
        let disclosure = NativeAnalysisAccountDisclosure(read: parts.fixture.read, hidden: false)
        #expect(!(await parts.session.performReviewed(disclosure: disclosure)))
        #expect(parts.session.failure == nil && parts.session.delivery == nil)
        #expect(await parts.model.calls == 0)
    }

    @Test("An unreadable source fails the request and empties history without a model call")
    func performSourceFailure() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        await parts.repository.setFailure(true)
        #expect(!(await parts.session.performReviewed(disclosure: disclosure)))
        #expect(parts.session.failure == .request(.generationFailed))
        #expect(parts.session.history.isEmpty && parts.session.delivery == nil)
        #expect(parts.session.prepared != nil && !parts.session.isRunning)
        #expect(await parts.model.calls == 0)
    }

    @Test("A model that becomes unavailable fails the request with its reason")
    func performModelUnavailable() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        await parts.model.setUnavailable(.disabled)
        #expect(!(await parts.session.performReviewed(disclosure: disclosure)))
        #expect(parts.session.failure == .request(.disabled))
        #expect(await parts.model.calls == 0)
    }

    @Test("An unfinished earlier attempt withholds the result and clears the review")
    func unfinishedAttemptWithholds() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        let prepared = try #require(parts.session.prepared)
        _ = try await parts.history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        #expect(parts.session.delivery == .withheld(prepared.request.run.id, .unknownOutcome))
        #expect(parts.session.prepared == nil && parts.session.pricing == nil)
        #expect(parts.session.history.isEmpty)
        #expect(await parts.model.calls == 0)
    }

    @Test("Stop during generation saves a cancelled attempt, and Stop outside a run does nothing")
    func cancelDuringGeneration() async throws {
        let parts = try AnalysisBehaviorParts(pauseGeneration: true)
        let disclosure = try await parts.reviewed()
        parts.session.cancel()
        #expect(!parts.session.stopRequested)
        let run = Task { await parts.session.performReviewed(disclosure: disclosure) }
        while await parts.model.calls == 0 { await Task.yield() }
        let running = parts.session.prepared
        parts.session.clearReview()
        #expect(parts.session.prepared == running)
        parts.session.cancel()
        #expect(parts.session.stopRequested)
        await parts.model.release()
        #expect(await run.value)
        guard case .saved(let record, .current) = parts.session.delivery else {
            Issue.record("The cancelled attempt was not saved"); return
        }
        #expect(record.state == .cancelled && record.failure == .cancelled)
        #expect(parts.session.history == [record])
        #expect(!parts.session.stopRequested && !parts.session.isRunning)
    }

    @Test("A rate limit allows one retry as a new visible attempt, then only a route choice")
    func rateLimitRetry() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        await parts.model.failNext(.rateLimited)
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        #expect(parts.session.attempt == 1 && parts.session.recovery == .tryAgain)
        await parts.model.failNext(.rateLimited)
        #expect(await parts.retry(disclosure))
        #expect(parts.session.attempt == 2 && parts.session.recovery == .chooseRoute)
        #expect(await parts.model.calls == 2)
        #expect(Set(parts.session.history.map(\.prepared.request.run.id)).count == 2)
        parts.session.clearReview()
        #expect(parts.session.attempt == 1 && parts.session.recovery == nil)
    }

    @Test("After a route change, a rate limit needs a new review and no retry can send the facts")
    func routeChangeStopsTheRetry() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        await parts.model.failNext(.rateLimited)
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        #expect(parts.session.recovery == .tryAgain)
        await parts.model.setModel("another.model")
        #expect(await parts.session.load(spaceID: parts.space, language: .english))
        #expect(parts.session.recovery == .reviewAgain)
        #expect(await parts.model.calls == 1)
    }

    @Test("A review does not survive a route change or the off route")
    func routeChangeClearsTheReview() async throws {
        let parts = try AnalysisBehaviorParts()
        _ = try await parts.reviewed()
        #expect(await parts.session.load(spaceID: parts.space, language: .english))
        #expect(parts.session.prepared != nil)
        await parts.model.setUnavailable(.analysisOff)
        #expect(await parts.session.load(spaceID: parts.space, language: .english))
        #expect(parts.session.prepared == nil && parts.session.pricing == nil)
    }

    @Test("A stop before the run is saved leaves no review to send and offers no retry")
    func stopBeforeTheRunIsSaved() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        let checks = await parts.model.readinessCalls
        await parts.model.pauseNextReadiness()
        let run = Task { await parts.session.performReviewed(disclosure: disclosure) }
        while await parts.model.readinessCalls == checks { await Task.yield() }
        parts.session.cancel()
        await parts.model.release()
        #expect(!(await run.value))
        #expect(parts.session.failure == .request(.cancelled))
        #expect(parts.session.prepared == nil && parts.session.recovery == nil)
        #expect(await parts.model.calls == 0)
    }

    @Test("The failure on screen keeps its request for a new review")
    func retainedRequest() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        await parts.model.failNext(.timedOut)
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        #expect(parts.session.recovery == .reviewAgain)
        #expect(parts.session.retainedRequest == parts.fixture.request)
        #expect(await parts.session.review(try parts.fixture.anotherRun(), disclosure: disclosure))
        #expect(parts.session.prepared != nil && parts.session.delivery == nil)
        #expect(await parts.model.calls == 1)
    }

    @Test("A successful retry ends with the answer and keeps the first attempt in history")
    func retrySucceeds() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        await parts.model.failNext(.rateLimited)
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        #expect(await parts.retry(disclosure))
        guard case .saved(let record, _) = parts.session.delivery else {
            Issue.record("The retry was not saved"); return
        }
        #expect(record.state == .validated && parts.session.recovery == nil)
        #expect(parts.session.history.count == 2)
        #expect(parts.session.history.contains { $0.state == .failed && $0.failure == .rateLimited })
    }

    @Test(
        "A failure without a retry offers no retry",
        arguments: [
            NativeAnalysisFailure.keyRejected, .creditExhausted, .timedOut, .refused,
        ])
    func noRetry(_ failure: NativeAnalysisFailure) async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        await parts.model.failNext(failure)
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        #expect(parts.session.recovery != .tryAgain)
    }

    @Test("A refusal is retained as refused and offers the account context")
    func refusal() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        await parts.model.failNext(.refused)
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        guard case .saved(let record, _) = parts.session.delivery else {
            Issue.record("The refusal was not saved"); return
        }
        #expect(record.state == .refused && record.failure == .refused && record.selection == nil)
        #expect(parts.session.recovery == .changeContext)
    }

    @Test("A stopped run and an unsupported language offer no retry")
    func cancelledAndUnsupported() async throws {
        let parts = try AnalysisBehaviorParts(pauseGeneration: true)
        let disclosure = try await parts.reviewed()
        let run = Task { await parts.session.performReviewed(disclosure: disclosure) }
        while await parts.model.calls == 0 { await Task.yield() }
        parts.session.cancel()
        await parts.model.release()
        #expect(await run.value)
        #expect(parts.session.recovery == nil)
        parts.session.clearReview()
        await parts.model.setUnavailable(.unsupportedLanguage)
        #expect(await parts.session.load(spaceID: parts.space, language: .russian))
        #expect(parts.session.readiness == .unavailable(.unsupportedLanguage))
        #expect(!(await parts.session.review(parts.fixture.request, disclosure: disclosure)))
        #expect(parts.session.failure == .request(.unsupportedLanguage) && parts.session.recovery == nil)
        #expect(await parts.model.calls == 1)
    }

    @Test("A model retired after the review stops the request before the model call")
    func retiredAfterReview() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        await parts.model.setUnavailable(.modelUnavailable)
        #expect(!(await parts.session.performReviewed(disclosure: disclosure)))
        #expect(parts.session.failure == .request(.modelUnavailable))
        #expect(parts.session.recovery == .chooseRoute)
        #expect(await parts.model.calls == 0)
    }

    @Test("A history record opens only in the loaded space and only while the source is readable")
    func openHistoryRecord() async throws {
        let parts = try AnalysisBehaviorParts()
        let runID = parts.fixture.request.run.id
        #expect(await parts.session.historyRecord(runID: runID) == .withheld(runID, .accessChanged))
        let disclosure = try await parts.reviewed()
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        let record = try #require(parts.session.history.first)
        #expect(await parts.session.historyRecord(runID: runID) == .saved(record, .current))
        await parts.repository.setFailure(true)
        #expect(await parts.session.historyRecord(runID: runID) == .withheld(runID, .accessChanged))
    }

    @Test("A retry saves the unsaved result into history; a failed source keeps it unsaved")
    func retryUnsavedHistory() async throws {
        let parts = try AnalysisBehaviorParts()
        #expect(!(await parts.session.retryHistory()))
        await parts.history.setFailure(validated: true)
        let disclosure = try await parts.reviewed()
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        guard case .historyUnsaved(let unsaved, _) = parts.session.delivery else {
            Issue.record("The final save did not fail"); return
        }
        await parts.repository.setFailure(true)
        #expect(!(await parts.session.retryHistory()))
        #expect(parts.session.failure == .historyUnavailable)
        #expect(parts.session.delivery == .historyUnsaved(unsaved, .current))
        await parts.repository.setFailure(false)
        await parts.history.setFailure(validated: false)
        #expect(await parts.session.retryHistory())
        guard case .saved(let saved, .current) = parts.session.delivery else {
            Issue.record("The retry did not save the result"); return
        }
        #expect(saved.state == .validated && saved.selection == unsaved.selection)
        #expect(parts.session.history == [saved])
        #expect(parts.session.failure == nil)
        #expect(await parts.model.calls == 1)
    }

    @Test("A saved result that history no longer holds is withheld")
    func savedResultLeavesHistory() async throws {
        let parts = try AnalysisBehaviorParts()
        await parts.history.setForgetValidated(true)
        let disclosure = try await parts.reviewed()
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        #expect(parts.session.delivery == .withheld(parts.fixture.request.run.id, .accessChanged))
        #expect(parts.session.prepared == nil && parts.session.pricing == nil)
        #expect(parts.session.history.isEmpty)
    }

    @Test("A source that fails right after the save withholds the saved result")
    func sourceLostAfterSave() async throws {
        let parts = try AnalysisBehaviorParts()
        await parts.history.failSourceAfterValidated(parts.repository)
        let disclosure = try await parts.reviewed()
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        #expect(parts.session.delivery == .withheld(parts.fixture.request.run.id, .accessChanged))
        #expect(parts.session.prepared == nil && parts.session.history.isEmpty)
    }

    @Test("The runs link counts the runs, and the device route sends without a review")
    func runCountAndDeviceReview() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        #expect(parts.session.runCount == 0)
        #expect(parts.session.reviewsBeforeSending)
        #expect(!parts.session.needsReview)
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        #expect(parts.session.runCount == 1)
    }

    @Test("Each question reads the review switch again, so a change in Settings applies at once")
    func reviewSwitchReadsAgainOnAsk() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        #expect(parts.session.reviewsBeforeSending)
        await parts.model.setReviews(false)
        #expect(await parts.retry(disclosure))
        #expect(!parts.session.reviewsBeforeSending)
    }

    @Test("A second submit during the first one is refused and does not count as another attempt")
    func askWhileAsking() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        #expect(parts.session.attempt == 1)
        async let first = parts.session.ask(
            disclosure: disclosure, retrying: true, request: { _ in try parts.fixture.anotherRun() })
        async let second = parts.session.ask(
            disclosure: disclosure, retrying: true, request: { _ in try parts.fixture.anotherRun() })
        let results = await [first, second]
        #expect(results.filter { $0 }.count == 1)
        #expect(parts.session.attempt == 2)
    }

}

@MainActor
private struct AnalysisBehaviorParts {
    let fixture: NativeAnalysisSessionFixture
    let repository: AnalysisBehaviorRepository
    let model: AnalysisBehaviorModel
    let history: AnalysisBehaviorHistory
    let session: NativeAnalysisSession
    var space: SpaceID { fixture.read.basis.spaceID }

    init(pauseGeneration: Bool = false) throws {
        fixture = try NativeAnalysisSessionFixture()
        repository = AnalysisBehaviorRepository(fixture.read)
        model = AnalysisBehaviorModel(pauseGeneration: pauseGeneration)
        history = AnalysisBehaviorHistory()
        session = NativeAnalysisSession(
            service: NativeAnalysisService(repository: repository, model: model, history: history, now: Date.init),
            now: Date.init)
    }

    func reviewed() async throws -> NativeAnalysisAccountDisclosure {
        let disclosure = NativeAnalysisAccountDisclosure(read: fixture.read, hidden: false)
        #expect(await session.load(spaceID: space, language: .english))
        #expect(await session.review(fixture.request, disclosure: disclosure))
        _ = try #require(session.prepared)
        return disclosure
    }

    func retry(_ disclosure: NativeAnalysisAccountDisclosure) async -> Bool {
        guard
            await session.ask(disclosure: disclosure, retrying: true, request: { _ in try fixture.anotherRun() })
        else { return false }
        return await session.performReviewed(disclosure: disclosure)
    }
}

private actor AnalysisBehaviorRepository: LedgerRepository {
    private let value: FinancialEngineRead
    private var failing = false
    private var readsBeforeFailure: Int?
    init(_ value: FinancialEngineRead) { self.value = value }
    func setFailure(_ value: Bool) { failing = value }
    func failAfter(reads count: Int) { readsBeforeFailure = count }
    func read(spaceID: SpaceID) throws -> FinancialEngineRead {
        if let remaining = readsBeforeFailure {
            if remaining == 0 { failing = true } else { readsBeforeFailure = remaining - 1 }
        }
        if failing { throw DomainValidationError.invalidState("controlled analysis source failure") }
        return value
    }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        throw DomainValidationError.invalidState("read-only analysis source")
    }
}

private actor AnalysisBehaviorModel: NativeAnalysisModel {
    private var reviews = true
    func setReviews(_ value: Bool) { reviews = value }
    func reviewsBeforeSending() -> Bool { reviews }
    private(set) var calls = 0
    private(set) var readinessCalls = 0
    private let pauseGeneration: Bool
    private var pauseReadiness = false
    private var unavailable: NativeAnalysisFailure?
    private var nextFailure: NativeAnalysisFailure?
    private var modelID = NativeAnalysisModelInfo.onDeviceModelID
    private var streams = false
    private var continuation: CheckedContinuation<Void, Never>?
    init(pauseGeneration: Bool) { self.pauseGeneration = pauseGeneration }
    func pauseNextReadiness() { pauseReadiness = true }
    func setUnavailable(_ reason: NativeAnalysisFailure) { unavailable = reason }
    func failNext(_ failure: NativeAnalysisFailure) { nextFailure = failure }
    func setModel(_ id: String) { modelID = id }
    func setStreams(_ value: Bool) { streams = value }
    func converse(
        _ input: NativeConversationInput,
        partial: @escaping @Sendable ([NativeConversationReply.Sentence]) async -> Void
    ) async throws -> NativeAnalysisSelection {
        if streams { await partial([.init(text: "The first value is {v1}.", evidence: ["v1"])]) }
        return try await converse(input)
    }
    func release() {
        continuation?.resume()
        continuation = nil
    }
    func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness {
        readinessCalls += 1
        if pauseReadiness {
            pauseReadiness = false
            await withCheckedContinuation { continuation = $0 }
        }
        if let unavailable { return .unavailable(unavailable) }
        return .available(.init(modelID: modelID, contextSize: 4096, runtime: "Controlled behavior model"))
    }
    func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection {
        calls += 1
        if let failure = nextFailure {
            nextFailure = nil
            throw failure
        }
        if pauseGeneration { await withCheckedContinuation { continuation = $0 } }
        return .init(reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])]))
    }
}

private actor AnalysisBehaviorHistory: NativeAnalysisHistoryStore {
    private var stored: [NativeAnalysisRecord] = []
    private var failRecords = false
    private var rejectValidated = false
    private var forgetValidated = false
    private var sourceAfterValidated: AnalysisBehaviorRepository?
    private var trashedIDs: Set<EntityID<AnalysisRun>> = []
    private var failTrashed = false
    private var recordsFailAfterTrash = false
    func setFailure(trashed: Bool) { failTrashed = trashed }
    func failRecordsAfterTrash() { recordsFailAfterTrash = true }
    func trash(runID: EntityID<AnalysisRun>, until: Date) async throws {
        trashedIDs.insert(runID)
        if recordsFailAfterTrash { failRecords = true }
    }
    func restore(runID: EntityID<AnalysisRun>, at instant: Date) async throws { trashedIDs.remove(runID) }
    func trashed(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID, at instant: Date) async throws
        -> [NativeTrashedAnalysisRun]
    {
        if failTrashed { throw DomainValidationError.invalidState("controlled trash failure") }
        return stored.filter { trashedIDs.contains($0.prepared.request.run.id) }
            .map { NativeTrashedAnalysisRun(record: $0, until: instant) }
    }
    func setFailure(records: Bool) { failRecords = records }
    func setFailure(validated: Bool) { rejectValidated = validated }
    func setForgetValidated(_ value: Bool) { forgetValidated = value }
    func failSourceAfterValidated(_ repository: AnalysisBehaviorRepository) { sourceAfterValidated = repository }
    func records(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID) throws -> [NativeAnalysisRecord] {
        if failRecords { throw DomainValidationError.invalidState("controlled history failure") }
        return stored.filter { !trashedIDs.contains($0.prepared.request.run.id) }
    }
    func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) async throws -> NativeAnalysisRecord {
        if rejectValidated && record.state == .validated { throw DomainValidationError.conflict }
        let id = record.prepared.request.run.id
        let accepted: NativeAnalysisRecord
        if let index = stored.firstIndex(where: { $0.prepared.request.run.id == id }) {
            guard stored[index].revision == expectedRevision else { throw DomainValidationError.conflict }
            accepted = NativeAnalysisRecord(
                prepared: record.prepared, state: record.state, selection: record.selection,
                failure: record.failure, withheldUsage: record.withheldUsage,
                revision: try stored[index].revision.advanced())
            stored[index] = accepted
        } else {
            accepted = record
            stored.append(record)
        }
        if record.state == .validated {
            if forgetValidated { stored.removeAll { $0.prepared.request.run.id == id } }
            if let source = sourceAfterValidated { await source.failAfter(reads: 1) }
        }
        return accepted
    }
}

@MainActor
extension NativeAnalysisSessionBehaviorTests {
    @Test("A run moves to the trash and back, and the open result of a trashed run closes")
    func trashAndRestore() async throws {
        let parts = try AnalysisBehaviorParts()
        #expect(!(await parts.session.trash(runID: parts.fixture.request.run.id)))
        #expect(!(await parts.session.restore(runID: parts.fixture.request.run.id)))
        let disclosure = try await parts.reviewed()
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        let runID = parts.fixture.request.run.id
        #expect(parts.session.history.count == 1)
        #expect(await parts.session.trash(runID: runID))
        #expect(parts.session.delivery == nil)
        #expect(parts.session.history.isEmpty)
        #expect(parts.session.trashed.map(\.record.prepared.request.run.id) == [runID])
        #expect(await parts.session.restore(runID: runID))
        #expect(parts.session.trashed.isEmpty)
        #expect(parts.session.history.map(\.prepared.request.run.id) == [runID])
    }

    @Test("A run that is not in the history cannot be trashed or restored")
    func trashUnknownRun() async throws {
        let parts = try AnalysisBehaviorParts()
        _ = try await parts.reviewed()
        #expect(!(await parts.session.trash(runID: try parts.fixture.anotherRun().run.id)))
        #expect(!(await parts.session.restore(runID: parts.fixture.request.run.id)))
        #expect(parts.session.prepared != nil)
    }

    @Test("A trash read failure empties the trash and reports it")
    func loadTrashFailure() async throws {
        let parts = try AnalysisBehaviorParts()
        await parts.session.loadTrash()
        #expect(parts.session.failure == nil)
        #expect(await parts.session.load(spaceID: parts.space, language: .english))
        await parts.history.setFailure(trashed: true)
        await parts.session.loadTrash()
        #expect(parts.session.trashed.isEmpty)
        #expect(parts.session.failure == .historyUnavailable)
    }

    @Test("A history read failure after a trash empties the history and reports it")
    func reloadHistoryFailure() async throws {
        let parts = try AnalysisBehaviorParts()
        let disclosure = try await parts.reviewed()
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        await parts.history.failRecordsAfterTrash()
        #expect(await parts.session.trash(runID: parts.fixture.request.run.id))
        #expect(parts.session.history.isEmpty)
        #expect(parts.session.failure == .historyUnavailable)
    }

    @Test("A result that is not saved still shows as a turn of its thread")
    func unsavedResultIsATurn() async throws {
        let parts = try AnalysisBehaviorParts()
        await parts.history.setFailure(validated: true)
        let disclosure = try await parts.reviewed()
        #expect(await parts.session.performReviewed(disclosure: disclosure))
        guard case .historyUnsaved(let unsaved, _) = parts.session.delivery else {
            Issue.record("The final save did not fail"); return
        }
        #expect(parts.session.turns.map(\.prepared.request.run.id).contains(unsaved.prepared.request.run.id))
    }

    @Test("The partial answer shows while the run is going and clears after it")
    func provisionalShowsDuringTheRun() async throws {
        let parts = try AnalysisBehaviorParts(pauseGeneration: true)
        await parts.model.setStreams(true)
        let disclosure = try await parts.reviewed()
        let run = Task { await parts.session.performReviewed(disclosure: disclosure) }
        while await parts.model.calls == 0 { await Task.yield() }
        while parts.session.provisional.isEmpty { await Task.yield() }
        #expect(!parts.session.provisional.isEmpty)
        await parts.model.release()
        #expect(await run.value)
        #expect(parts.session.provisional.isEmpty)
    }
}
