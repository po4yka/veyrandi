import VeyrandiApplication
import VeyrandiCore

extension NativeEntrySession {
    @discardableResult public func useSuggestedRule() -> Bool {
        guard !busy, !saved, let value = draft, value.prepared == nil, let book = ledger.book else { return false }
        let next: NativeEntryDraft
        do {
            next = try NativeRuleSuggestion.applying(to: value, in: book)
        } catch {
            if !(error is DomainValidationError) { NativeFailureLog.record("entry rule apply", error) }
            return false
        }
        updateInput(confirmingRules: true) { $0 = next }
        return true
    }
}
