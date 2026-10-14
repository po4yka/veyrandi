import VeyrandiCore

public extension NativeAnalysisRecord {
    func validate() throws {
        _ = try prepared.validatedContext()
        switch state {
        case .generating, .unknown:
            guard selection == nil, failure == nil else { throw NativeAnalysisFailure.invalidOutput }
        case .validated:
            guard let selection, failure == nil else { throw NativeAnalysisFailure.invalidOutput }
            try prepared.validate(selection)
        case .cancelled:
            guard selection == nil, failure == .cancelled else { throw NativeAnalysisFailure.invalidOutput }
        case .failed, .refused:
            guard selection == nil, failure != nil else { throw NativeAnalysisFailure.invalidOutput }
        default: throw NativeAnalysisFailure.invalidOutput
        }
    }
}

public extension NativeAnalysisPrepared {
    func validate(_ selection: NativeAnalysisSelection) throws {
        let expected = facts.filter { request.question.includes($0.kind) }
        let identifiers = selection.blocks.flatMap(\.factIDs)
        guard Set(identifiers) == Set(expected.map(\.id)), identifiers.count == expected.count,
            Set(selection.blocks.map(\.section)).count == selection.blocks.count
        else { throw NativeAnalysisFailure.invalidOutput }
        for block in selection.blocks {
            guard !block.factIDs.isEmpty else { throw NativeAnalysisFailure.invalidOutput }
            for id in block.factIDs {
                guard let fact = expected.first(where: { $0.id == id }) else {
                    throw NativeAnalysisFailure.invalidOutput
                }
                guard block.section == fact.kind.section else { throw NativeAnalysisFailure.invalidOutput }
            }
        }
    }
}

extension NativeAnalysisQuestion {
    func includes(_ kind: NativeAnalysisFactKind) -> Bool {
        switch self {
        case .overview: true
        case .deficits: kind == .deficit
        case .missingBalances: kind == .missingOpening || kind == .beforeOpening
        }
    }
}

extension NativeAnalysisFactKind {
    var section: NativeAnalysisSection {
        switch self {
        case .balance: .balances
        case .deficit: .needsReview
        case .beforeOpening, .missingOpening: .coverage
        }
    }
}
