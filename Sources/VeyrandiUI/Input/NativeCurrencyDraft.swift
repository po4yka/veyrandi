import VeyrandiCore

struct NativeCurrencyDraft<Value> {
    private var amounts: [Currency: Value] = [:]

    mutating func change(from old: Currency?, to new: Currency?, current: Value, empty: Value) -> Value {
        guard old != new else { return current }
        if let old { amounts[old] = current }
        if let new, let previous = amounts[new] { return previous }
        return old == nil ? current : empty
    }
}
