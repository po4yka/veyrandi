import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAnalysisServiceBranchTests {
    @Test func aChangedModelRouteRefusesToDispatch() async throws {
        let fixture = try AnalysisPreparationFixture()
        let model = SwitchingRouteModel(), history = ExecutionHistory()
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: model, history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        await model.switchRoute()
        await #expect(throws: NativeAnalysisFailure.routeChanged) { try await service.perform(prepared) }
        #expect(await history.rows.isEmpty)
    }

    @Test func cancelDuringTheStartReceiptRetainsACancelledRecord() async throws {
        let fixture = try AnalysisPreparationFixture()
        let model = ExecutionModel(), history = HookedAnalysisHistory()
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: model, history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        await history.onStart { await service.cancel(runID: prepared.request.run.id) }
        guard case .saved(let record, .current) = try await service.perform(prepared) else {
            Issue.record("Cancelled receipt lost"); return
        }
        #expect(record.state == .cancelled && record.failure == .cancelled)
        #expect(await model.calls == 0)
    }

    @Test func accessChangedDuringTheStartReceiptFailsTheRunWithoutDispatch() async throws {
        let fixture = try AnalysisPreparationFixture()
        let repository = ExecutionRepository(fixture.read), model = ExecutionModel(), history = HookedAnalysisHistory()
        let service = NativeAnalysisService(repository: repository, model: model, history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        let changed = try changedAnalysisRead(fixture.read, access: Revision(1))
        await history.onStart { await repository.replace(changed) }
        #expect(try await service.perform(prepared) == .withheld(prepared.request.run.id, .accessChanged))
        #expect(await history.rows.first?.state == .failed)
        #expect(await model.calls == 0)
    }

    @Test func aSavedRunOpensCurrentAndAnUnknownRunIsWithheld() async throws {
        let fixture = try AnalysisPreparationFixture()
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: ExecutionModel(), history: HookedAnalysisHistory(),
            now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        guard case .saved(let record, .current) = try await service.perform(prepared) else {
            Issue.record("Run not saved"); return
        }
        let spaceID = prepared.source.spaceID
        let opened = try await service.openRecord(runID: prepared.request.run.id, spaceID: spaceID)
        #expect(opened == .saved(record, .current))
        let unknown = EntityID<AnalysisRun>()
        #expect(try await service.openRecord(runID: unknown, spaceID: spaceID) == .withheld(unknown, .accessChanged))
    }

    @Test func aRunMovesToTrashAndBackWithinTheRetentionWindow() async throws {
        let fixture = try AnalysisPreparationFixture()
        let history = HookedAnalysisHistory()
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: ExecutionModel(), history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        _ = try await service.perform(prepared)
        let runID = prepared.request.run.id, spaceID = prepared.source.spaceID
        let instant = Date(timeIntervalSince1970: 1_700_000_000)

        try await service.trash(runID: runID, spaceID: spaceID, at: instant)
        #expect(try await service.records(spaceID: spaceID).isEmpty)
        let trashed = try await service.trashed(spaceID: spaceID, at: instant)
        #expect(trashed.map(\.record.prepared.request.run.id) == [runID])
        #expect(trashed.first?.until == instant.addingTimeInterval(30 * 86_400))

        try await service.restore(runID: runID, spaceID: spaceID, at: instant)
        #expect(try await service.records(spaceID: spaceID).count == 1)
        #expect(try await service.trashed(spaceID: spaceID, at: instant).isEmpty)
    }

    @Test func trashAndRestoreRefuseAnUnknownRun() async throws {
        let fixture = try AnalysisPreparationFixture()
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: ExecutionModel(), history: HookedAnalysisHistory(),
            now: Date.init)
        let spaceID = fixture.read.basis.spaceID, instant = Date(timeIntervalSince1970: 1_700_000_000)
        await #expect(throws: NativeAnalysisFailure.accessChanged) {
            try await service.trash(runID: EntityID(), spaceID: spaceID, at: instant)
        }
        await #expect(throws: NativeAnalysisFailure.accessChanged) {
            try await service.restore(runID: EntityID(), spaceID: spaceID, at: instant)
        }
    }
}

actor SwitchingRouteModel: NativeAnalysisModel {
    private var modelID = NativeAnalysisModelInfo.onDeviceModelID
    func switchRoute() { modelID = "controlled.other-model" }
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(modelID: modelID, contextSize: 4096, runtime: "Controlled route"))
    }
    func converse(_ input: NativeConversationInput) -> NativeAnalysisSelection {
        .init(reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])]))
    }
}

actor HookedAnalysisHistory: NativeAnalysisHistoryStore {
    private(set) var rows: [NativeAnalysisRecord] = []
    private var trashedUntil: [EntityID<AnalysisRun>: Date] = [:]
    private var start: (@Sendable () async -> Void)?
    func onStart(_ hook: @escaping @Sendable () async -> Void) { start = hook }

    func records(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID) -> [NativeAnalysisRecord] {
        rows.filter { trashedUntil[$0.prepared.request.run.id] == nil }
    }

    func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) async throws -> NativeAnalysisRecord {
        if record.state == .generating, let hook = start { await hook() }
        if let index = rows.firstIndex(where: { $0.prepared.request.run.id == record.prepared.request.run.id }) {
            guard rows[index].revision == expectedRevision else { throw DomainValidationError.conflict }
            let accepted = NativeAnalysisRecord(
                prepared: record.prepared, state: record.state, selection: record.selection,
                failure: record.failure, withheldUsage: record.withheldUsage,
                revision: try rows[index].revision.advanced())
            rows[index] = accepted; return accepted
        }
        guard expectedRevision == nil else { throw DomainValidationError.conflict }
        rows.append(record); return record
    }

    func trash(runID: EntityID<AnalysisRun>, until: Date) { trashedUntil[runID] = until }
    func restore(runID: EntityID<AnalysisRun>, at instant: Date) { trashedUntil[runID] = nil }
    func trashed(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID, at instant: Date)
        -> [NativeTrashedAnalysisRun]
    {
        rows.compactMap { row in trashedUntil[row.prepared.request.run.id].map { .init(record: row, until: $0) } }
    }
}

private func changedAnalysisRead(_ original: FinancialEngineRead, access: Revision) throws -> FinancialEngineRead {
    let book = original.ledger, basis = original.basis
    let ledger = try LedgerBook(
        spaceID: book.spaceID, generation: book.generation,
        accounts: book.accounts, units: book.units, openings: book.openings, events: book.events,
        catalog: book.catalog, planning: book.planning, execution: book.execution)
    return try .init(
        ledger: ledger,
        basis: .init(
            spaceID: basis.spaceID, principal: basis.principal, storeID: basis.storeID,
            storeGeneration: ledger.generation,
            accessRevision: .init(spaceID: basis.spaceID, generation: access)))
}
