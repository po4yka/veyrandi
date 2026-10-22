import VeyrandiApplication

extension NativeEntrySession {
    @discardableResult public func useSuggestedRule() -> Bool {
        guard !busy, !saved, let value = draft, value.prepared == nil, let book = ledger.book else { return false }
        guard let next = try? NativeRuleSuggestion.applying(to: value, in: book) else { return false }
        updateInput(confirmingRules: true) { $0 = next }
        return true
    }
}
