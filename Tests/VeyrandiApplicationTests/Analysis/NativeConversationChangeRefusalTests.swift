import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private actor ChangeModel: NativeAnalysisModel {
    private let change: @Sendable (NativeConversationInput) -> NativeConversationReply.Change
    init(change: @escaping @Sendable (NativeConversationInput) -> NativeConversationReply.Change) {
        self.change = change
    }
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4_096, runtime: "Synthetic"))
    }
    func converse(_ input: NativeConversationInput) -> NativeAnalysisSelection {
        .init(reply: .init(sentences: [.init(text: "Look here.", evidence: [])], changes: [change(input)]))
    }
}

struct NativeConversationChangeRefusalTests {
    private func run(
        _ change: @escaping @Sendable (NativeConversationInput) -> NativeConversationReply.Change
    ) async throws -> NativeAnalysisRecord {
        let fixture = try SpendingFixture()
        let service = NativeAnalysisService(
            repository: try SpendingRepository(fixture.read), model: ChangeModel(change: change),
            history: SpendingHistory(), now: Date.init)
        let prepared = try await service.prepare(fixture.request())
        guard case .saved(let record, _) = try await service.perform(prepared) else {
            throw NativeAnalysisFailure.generationFailed
        }
        return record
    }

    @Test func aChangeToAnOfferedRecordAndCategoryIsAccepted() async throws {
        let record = try await run { input in
            .init(record: input.context.records.first?.id ?? "", category: input.context.categories.first?.id ?? "")
        }
        #expect(record.state == .validated)
        #expect(record.answer != nil)
    }

    @Test func aChangeToARecordThatWasNotOfferedRefusesTheReply() async throws {
        let record = try await run { _ in .init(record: "r999", category: "") }
        #expect(record.state != .validated)
        #expect(record.answer == nil)
    }

    @Test func aCategoryChangeToACategoryThatWasNotOfferedRefusesTheReply() async throws {
        let record = try await run { input in
            .init(record: input.context.records.first?.id ?? "missing", category: "c999")
        }
        #expect(record.state != .validated)
        #expect(record.answer == nil)
    }
}
