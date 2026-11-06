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
        if conversation != nil {
            guard let reply = selection.reply, selection.blocks.isEmpty else {
                throw NativeAnalysisFailure.invalidOutput
            }
            _ = try answer(reply)
            return
        }
        guard selection.reply == nil else { throw NativeAnalysisFailure.invalidOutput }
        if let spending { return try validate(selection, spending: spending) }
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

    /// Drivers went up and offsets went down. The model chooses which of them explain the change, at most five
    /// of each, and each fact once.
    private func validate(_ selection: NativeAnalysisSelection, spending: NativeSpendingFacts) throws {
        let identifiers = selection.blocks.flatMap(\.factIDs)
        // An empty answer is valid only when no offered category changed.
        let changed = spending.offered.contains { $0.kind != .unchanged }
        guard Set(identifiers).count == identifiers.count, !changed || !selection.blocks.isEmpty,
            Set(selection.blocks.map(\.section)).count == selection.blocks.count
        else { throw NativeAnalysisFailure.invalidOutput }
        for block in selection.blocks {
            let kind: NativeAnalysisFactKind
            switch block.section {
            case .drivers: kind = .increase
            case .offsets: kind = .decrease
            default: throw NativeAnalysisFailure.invalidOutput
            }
            guard (1...NativeAnalysisSelection.spendingLimit).contains(block.factIDs.count) else {
                throw NativeAnalysisFailure.invalidOutput
            }
            for id in block.factIDs {
                guard spending.offered.first(where: { $0.id == id })?.kind == kind else {
                    throw NativeAnalysisFailure.invalidOutput
                }
            }
        }
    }
}

extension NativeAnalysisSelection {
    /// The most categories that one section of the spending explanation names.
    public static let spendingLimit = 5
}

extension NativeAnalysisQuestion {
    func includes(_ kind: NativeAnalysisFactKind) -> Bool {
        switch self {
        case .overview: [.balance, .deficit, .beforeOpening, .missingOpening].contains(kind)
        case .deficits: kind == .deficit
        case .missingBalances: kind == .missingOpening || kind == .beforeOpening
        case .spending: false
        }
    }
}

extension NativeAnalysisFactKind {
    var section: NativeAnalysisSection {
        switch self {
        case .balance: .balances
        case .deficit: .needsReview
        case .beforeOpening, .missingOpening: .coverage
        case .increase: .drivers
        case .decrease, .unchanged: .offsets
        }
    }
}
