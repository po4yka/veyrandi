import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAnalysisExecutionTests {
    @Test func completedRequestRetainsOriginalGroundedHistoryAndDoesNotRedispatch() async throws {
        let fixture = try AnalysisPreparationFixture()
        let model = ExecutionModel(), history = ExecutionHistory()
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: model, history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        let delivery = try await service.perform(prepared)
        guard case .saved(let record, .current) = delivery else {
            Issue.record("Completed result was not saved"); return
        }
        #expect(record.state == .validated)
        #expect(record.answer != nil)
        #expect(await history.rows.count == 1)
        #expect(try await service.perform(prepared) == delivery)
        #expect(await model.calls == 1)
    }
}

actor ExecutionRepository: LedgerRepository {
    var value: FinancialEngineRead
    init(_ value: FinancialEngineRead) { self.value = value }
    func read(spaceID: SpaceID) -> FinancialEngineRead { value }
    func replace(_ value: FinancialEngineRead) { self.value = value }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        throw DomainValidationError.invalidState("Controlled read-only repository")
    }
}

actor ExecutionModel: NativeAnalysisModel {
    private(set) var calls = 0
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4096, runtime: "Controlled execution boundary"))
    }
    func converse(_ input: NativeConversationInput) -> NativeAnalysisSelection {
        calls += 1
        return .init(reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])]))
    }
}

actor ExecutionHistory: NativeAnalysisHistoryStore {
    private(set) var rows: [NativeAnalysisRecord] = []
    var failBegin = false
    var failCompletion = false
    func setFailures(begin: Bool = false, completion: Bool = false) { failBegin = begin; failCompletion = completion }
    func records(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID) -> [NativeAnalysisRecord] { rows }
    func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) throws -> NativeAnalysisRecord {
        if (record.state == .generating && failBegin) || (record.state != .generating && failCompletion) {
            throw DomainValidationError.invalidState("Controlled history failure")
        }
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
}
