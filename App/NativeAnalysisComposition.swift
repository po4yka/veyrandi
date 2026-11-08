import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

/// The shipping composition always uses the real on-device model.
enum NativeAnalysisComposition {
    static func model() -> any NativeAnalysisModel {
        #if DEBUG
            if let mode = controlledTestMode(ProcessInfo.processInfo.arguments) {
                return NativeControlledAnalysisModel(mode: mode)
            }
        #endif
        return FoundationModelsAnalysisModel()
    }

    #if DEBUG
        private static func controlledTestMode(_ arguments: [String]) -> NativeControlledAnalysisMode? {
            guard let store = arguments.firstIndex(of: "-native-test-store"),
                arguments.indices.contains(store + 1), UUID(uuidString: arguments[store + 1]) != nil,
                let model = arguments.firstIndex(of: "-native-test-analysis"),
                arguments.indices.contains(model + 1)
            else { return nil }
            return NativeControlledAnalysisMode(rawValue: arguments[model + 1])
        }
    #endif
}

#if DEBUG
    /// `ready` answers at once. `slow` answers the first request at once and holds every later request for twenty
    /// seconds, so a UI test can navigate while a generation runs.
    private enum NativeControlledAnalysisMode: String {
        case ready
        case slow
    }

    /// Deterministic model boundary for an explicitly isolated native UI test. No generated financial data.
    private actor NativeControlledAnalysisModel: NativeAnalysisModel {
        private let mode: NativeControlledAnalysisMode
        private var requests = 0

        init(mode: NativeControlledAnalysisMode) {
            self.mode = mode
        }

        func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness {
            .available(.init(contextSize: 4096, runtime: "Controlled native UI test model"))
        }

        /// Names the first value and proposes the first record in another category, so a test can reach the
        /// evidence, the preview and Apply with no provider.
        func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection {
            requests += 1
            if mode == .slow, requests > 1 { try await Task.sleep(for: .seconds(20)) }
            try Task.checkCancellation()
            guard let value = input.values.first else { throw NativeAnalysisFailure.invalidOutput }
            let record = input.context.records.first
            let other = input.context.categories.first { $0.category != record?.category }
            if input.question.contains("unchecked") {
                return .init(reply: .init(sentences: [.init(text: "You spent 70.00.", evidence: [])]))
            }
            let sentences: [NativeConversationReply.Sentence] = [
                .init(text: "The first value is {\(value.id)}.", evidence: [value.id])
            ]
            guard let record else { return .init(reply: .init(sentences: sentences)) }
            // "tag" proposes the first tag; "move" proposes another selected account in the same currency.
            let lower = input.question.lowercased()
            if lower.contains("tag"), let tag = input.context.tags.first {
                return .init(reply: .init(sentences: sentences, changes: [.init(record: record.id, tags: [tag.id])]))
            }
            if lower.contains("move"),
                let account = input.context.accounts.first(where: {
                    $0.unit != record.unit
                        && $0.currency == input.context.accounts.first { $0.unit == record.unit }?.currency
                })
            {
                return .init(
                    reply: .init(sentences: sentences, changes: [.init(record: record.id, account: account.id)]))
            }
            return .init(
                reply: .init(
                    sentences: sentences, changes: other.map { [.init(record: record.id, category: $0.id)] } ?? []))
        }
    }
#endif
