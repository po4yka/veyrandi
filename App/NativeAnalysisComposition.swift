import Foundation
import VeyrandiApplication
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

        func generate(_ input: NativeAnalysisModelInput) async throws -> NativeAnalysisSelection {
            requests += 1
            if mode == .slow, requests > 1 { try await Task.sleep(for: .seconds(20)) }
            try Task.checkCancellation()
            let facts = input.facts.filter {
                switch input.question {
                case .overview: true
                case .deficits: $0.kind == .deficit
                case .missingBalances: $0.kind == .beforeOpening || $0.kind == .missingOpening
                case .spending: $0.kind == .increase || $0.kind == .decrease
                }
            }
            let groups = Dictionary(grouping: facts) { Self.section($0.kind) }
            let sections: [NativeAnalysisSection] = [.balances, .needsReview, .coverage, .drivers, .offsets]
            return .init(
                blocks: sections.compactMap { section in
                    guard let group = groups[section] else { return nil }
                    return .init(section: section, factIDs: Self.selected(group, question: input.question))
                })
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
                return .init(blocks: [], reply: .init(sentences: [.init(text: "You spent 70.00.", evidence: [])]))
            }
            return .init(
                blocks: [],
                reply: .init(
                    sentences: [.init(text: "The first value is {\(value.id)}.", evidence: [value.id])],
                    changes: record.flatMap { record in
                        other.map { [.init(record: record.id, category: $0.id)] }
                    } ?? []))
        }

        private static func section(_ kind: NativeAnalysisFactKind) -> NativeAnalysisSection {
            switch kind {
            case .balance: .balances
            case .deficit: .needsReview
            case .beforeOpening, .missingOpening: .coverage
            case .increase: .drivers
            case .decrease, .unchanged: .offsets
            }
        }

        /// A spending section names at most the five largest changes, in rank order.
        private static func selected(
            _ group: [NativeAnalysisFactDescriptor], question: NativeAnalysisQuestion
        ) -> [String] {
            guard question == .spending else { return group.map(\.id) }
            let ordered = group.sorted { ($0.rank ?? 0) < ($1.rank ?? 0) }
            return ordered.prefix(NativeAnalysisSelection.spendingLimit).map(\.id)
        }
    }
#endif
