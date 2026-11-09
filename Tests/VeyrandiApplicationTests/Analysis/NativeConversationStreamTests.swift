import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Streams one sentence, then a sentence with a written number, and replies with the first sentence only.
private actor StreamingModel: NativeAnalysisModel {
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4_096, runtime: "Synthetic"))
    }
    func converse(_ input: NativeConversationInput) -> NativeAnalysisSelection {
        .init(reply: .init(sentences: [.init(text: "Unused {v1}.", evidence: ["v1"])]))
    }
    func converse(
        _ input: NativeConversationInput,
        partial: @escaping @Sendable ([NativeConversationReply.Sentence]) async -> Void
    ) async throws -> NativeAnalysisSelection {
        let first = NativeConversationReply.Sentence(text: "You spent {v3} this month.", evidence: ["v3"])
        let second = NativeConversationReply.Sentence(text: "That is about 80 euros.", evidence: [])
        await partial([first])
        await partial([first, second])
        return .init(reply: .init(sentences: [first]))
    }
}

/// A streamed answer shows complete sentences in order as provisional text. No amount shows before the check,
/// and a sentence with a written number stops the provisional text.
struct NativeConversationStreamTests {
    @Test func aTokenShowsAsAPlaceholderAndAnUncheckedAmountStopsTheText() async throws {
        let fixture = try SpendingFixture()
        let prepared = try await fixture.service().prepare(fixture.request())
        let raw: [NativeConversationReply.Sentence] = [
            .init(text: "You spent {v3} this month.", evidence: ["v3"]),
            .init(text: "That is about eighty euros.", evidence: []),
            .init(text: "Groceries rose.", evidence: []),
        ]
        #expect(prepared.provisional(raw) == ["You spent … this month."])
        #expect(prepared.provisional([.init(text: "It was {v99}.", evidence: [])]).isEmpty)
    }

    @Test func completeSentencesComeFromAnUnfinishedJSONReply() {
        let text =
            #"{"sentences":[{"text":"First {v1}.","evidence":["v1"]},"#
            + #"{"evidence":[],"text":"Second."},{"text":"Thi"#
        let sentences = NativeConversationProvisional.partialReply(text)
        #expect(sentences.map(\.text) == ["First {v1}.", "Second."])
        #expect(sentences.first?.evidence == ["v1"])
        #expect(NativeConversationProvisional.partialReply(#"{"sent"#).isEmpty)
        let escaped = #"{"sentences":[{"text":"A \"quoted\" } brace","evidence":[]}"#
        #expect(NativeConversationProvisional.partialReply(escaped).map(\.text) == [#"A "quoted" } brace"#])
    }

    @Test func theServicePassesEachProvisionalStepAndKeepsTheCheckedAnswer() async throws {
        let fixture = try SpendingFixture()
        let model = StreamingModel()
        let service = NativeAnalysisService(
            repository: SpendingRepository(try fixture.read), model: model, history: SpendingHistory())
        let prepared = try await service.prepare(fixture.request())
        let steps = StepLog()
        guard case .saved(let record, _) = try await service.perform(prepared, partial: { await steps.add($0) })
        else {
            Issue.record("The answer did not save.")
            return
        }
        #expect(await steps.items == [["You spent … this month."]], "An unchanged step is not sent again.")
        #expect(record.state == .validated)
        #expect(record.answer?.sentences.count == 1)
    }
}

private actor StepLog {
    private(set) var items: [[String]] = []
    func add(_ step: [String]) { items.append(step) }
}
