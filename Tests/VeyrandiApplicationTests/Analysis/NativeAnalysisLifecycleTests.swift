import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAnalysisLifecycleTests {
    @Test func changedGenerationAfterCompletionHidesTheAnswerAndKeepsTheHistoricalSource() async throws {
        let fixture = try AnalysisPreparationFixture()
        let repository = ExecutionRepository(fixture.read), model = PausedAnalysisModel(), history = ExecutionHistory()
        let service = NativeAnalysisService(repository: repository, model: model, history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        let task = Task { try await service.perform(prepared) }
        await model.waitForStart()
        await repository.replace(try changedRead(fixture.read, generation: Revision(1)))
        await model.complete()
        let result = try await task.value
        guard case .saved(let record, .changedSource(let generation)) = result else {
            Issue.record("Historical completion lost"); return
        }
        #expect(generation == Revision(1))
        #expect(record.state == .failed && record.failure == .staleReview && record.selection == nil)
        #expect(record.prepared.source == fixture.read.basis)
        #expect(record.prepared.facts == prepared.facts)
        #expect(await model.calls == 1)
    }

    @Test(arguments: [AuthorityChange.access, .principal, .store])
    func changedAccessWithholdsResultAndHistoryAfterActualCompletion(_ change: AuthorityChange) async throws {
        let fixture = try AnalysisPreparationFixture()
        let repository = ExecutionRepository(fixture.read), model = PausedAnalysisModel(), history = ExecutionHistory()
        let service = NativeAnalysisService(repository: repository, model: model, history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        let task = Task { try await service.perform(prepared) }
        await model.waitForStart()
        await repository.replace(
            try changedRead(
                fixture.read, access: change == .access ? Revision(1) : nil,
                principal: change == .principal ? EntityID<LocalIdentity>() : nil,
                store: change == .store ? UUID() : nil))
        await model.complete()
        #expect(try await task.value == .withheld(prepared.request.run.id, .accessChanged))
        #expect(await history.rows.first?.state == .failed)
        #expect(try await service.records(spaceID: prepared.source.spaceID).isEmpty)
        #expect(await model.calls == 1)
    }

    @Test func cancelKeepsOriginalReceiptAndRejectsLatePositiveModelCompletion() async throws {
        let fixture = try AnalysisPreparationFixture()
        let model = PausedAnalysisModel(), history = ExecutionHistory()
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: model, history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        let task = Task { try await service.perform(prepared) }
        await model.waitForStart()
        await service.cancel(runID: prepared.request.run.id)
        await model.complete()
        guard case .saved(let record, .current) = try await task.value else {
            Issue.record("Cancelled receipt lost"); return
        }
        #expect(record.state == .cancelled)
        #expect(record.failure == .cancelled)
        #expect(record.selection == nil)
        #expect(try await service.perform(prepared) == .saved(record, .current))
        #expect(await model.calls == 1)
    }

    @Test func cancelledCallerStillRetainsAttemptReceipt() async throws {
        let fixture = try AnalysisPreparationFixture()
        let model = PausedAnalysisModel(), history = ExecutionHistory()
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: model, history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        let task = Task { try await service.perform(prepared) }
        await model.waitForStart()
        task.cancel()
        await model.complete()
        guard case .saved(let record, .current) = try await task.value else {
            Issue.record("Caller cancellation lost history"); return
        }
        #expect(record.state == .cancelled)
        #expect(await history.rows.first?.state == .cancelled)
    }

    @Test func duplicatePendingRequestCannotDispatchAnotherGeneration() async throws {
        let fixture = try AnalysisPreparationFixture()
        let model = PausedAnalysisModel(), history = ExecutionHistory()
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: model, history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        let task = Task { try await service.perform(prepared) }
        await model.waitForStart()
        await #expect(throws: NativeAnalysisFailure.alreadyInProgress) { try await service.perform(prepared) }
        await model.complete()
        _ = try await task.value
        #expect(await model.calls == 1)
        #expect(await history.rows.count == 1)
    }
}

actor PausedAnalysisModel: NativeAnalysisModel {
    private(set) var calls = 0
    private var started: CheckedContinuation<Void, Never>?
    private var completion: CheckedContinuation<NativeAnalysisSelection, Never>?
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4096, runtime: "Controlled delayed completion"))
    }
    func converse(_ input: NativeConversationInput) async -> NativeAnalysisSelection {
        calls += 1
        return await withCheckedContinuation { continuation in
            completion = continuation; started?.resume(); started = nil
        }
    }
    func waitForStart() async {
        if calls > 0 { return }
        await withCheckedContinuation { started = $0 }
    }
    func complete() {
        completion?.resume(
            returning: .init(reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])])))
        completion = nil
    }
}

enum AuthorityChange: Sendable { case access, principal, store }

private func changedRead(
    _ original: FinancialEngineRead, generation: Revision? = nil, access: Revision? = nil,
    principal: EntityID<LocalIdentity>? = nil, store: UUID? = nil
) throws -> FinancialEngineRead {
    let book = original.ledger, basis = original.basis
    let ledger = try LedgerBook(
        spaceID: book.spaceID, generation: generation ?? book.generation,
        accounts: book.accounts, units: book.units, openings: book.openings, events: book.events,
        catalog: book.catalog, planning: book.planning, execution: book.execution)
    return try .init(
        ledger: ledger,
        basis: .init(
            spaceID: basis.spaceID, principal: principal ?? basis.principal, storeID: store ?? basis.storeID,
            storeGeneration: ledger.generation,
            accessRevision: .init(spaceID: basis.spaceID, generation: access ?? basis.accessRevision.generation)))
}
