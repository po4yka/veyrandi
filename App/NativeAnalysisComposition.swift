import Foundation
import VeyrandiApplication
import VeyrandiIntegrations

/// The shipping composition always uses the real on-device model.
enum NativeAnalysisComposition {
    static func model() -> any NativeAnalysisModel {
        #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            if isControlledTest(arguments) {
                return NativeControlledAnalysisModel()
            }
        #endif
        return FoundationModelsAnalysisModel()
    }

    #if DEBUG
        private static func isControlledTest(_ arguments: [String]) -> Bool {
            guard let store = arguments.firstIndex(of: "-native-test-store"),
                arguments.indices.contains(store + 1), UUID(uuidString: arguments[store + 1]) != nil,
                let model = arguments.firstIndex(of: "-native-test-analysis"),
                arguments.indices.contains(model + 1)
            else { return false }
            return arguments[model + 1] == "ready"
        }
    #endif
}

#if DEBUG
    /// Deterministic model boundary for an explicitly isolated native UI test. No generated financial data.
    private actor NativeControlledAnalysisModel: NativeAnalysisModel {
        func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness {
            .available(.init(contextSize: 4096, runtime: "Controlled native UI test model"))
        }

        func generate(_ input: NativeAnalysisModelInput) async throws -> NativeAnalysisSelection {
            try Task.checkCancellation()
            let facts = input.facts.filter {
                switch input.question {
                case .overview: true
                case .deficits: $0.kind == .deficit
                case .missingBalances: $0.kind == .beforeOpening || $0.kind == .missingOpening
                }
            }
            let groups = Dictionary(grouping: facts) { fact -> NativeAnalysisSection in
                switch fact.kind {
                case .balance: NativeAnalysisSection.balances
                case .deficit: .needsReview
                case .beforeOpening, .missingOpening: .coverage
                }
            }
            let sections: [NativeAnalysisSection] = [.balances, .needsReview, .coverage]
            return .init(
                blocks: sections.compactMap { section in
                    guard let group = groups[section] else { return nil }
                    return .init(section: section, factIDs: group.map(\.id))
                })
        }
    }
#endif
