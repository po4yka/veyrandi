import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAnalysisRecoveryTests {
    @Test func completionSaveFailureRetriesOnlyOriginalHistoryWithoutModelReplay() async throws {
        let fixture = try AnalysisPreparationFixture()
        let model = ExecutionModel(), history = ExecutionHistory()
        await history.setFailures(completion: true)
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: model, history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        let delivery = try await service.perform(prepared)
        guard case .historyUnsaved(let record, .current) = delivery else {
            Issue.record("Missing explicit unsaved outcome"); return
        }
        #expect(record.state == .validated)
        #expect(await history.rows.first?.state == .generating)
        await history.setFailures()
        let retained = try await service.retainHistory(record)
        guard case .saved(let accepted, .current) = retained else {
            Issue.record("Original history not retained"); return
        }
        #expect(accepted.prepared == prepared)
        #expect(accepted.state == .validated)
        #expect(await history.rows.count == 1)
        #expect(await model.calls == 1)
    }

    @Test func beginSaveFailureNeverDispatchesModel() async throws {
        let fixture = try AnalysisPreparationFixture()
        let model = ExecutionModel(), history = ExecutionHistory()
        await history.setFailures(begin: true)
        let service = NativeAnalysisService(
            repository: ExecutionRepository(fixture.read), model: model, history: history, now: Date.init)
        let prepared = try await service.prepare(fixture.request)
        await #expect(throws: (any Error).self) { try await service.perform(prepared) }
        #expect(await model.calls == 0)
        #expect(await history.rows.isEmpty)
    }
}
