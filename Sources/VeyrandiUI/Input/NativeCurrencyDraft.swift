import VeyrandiCore

struct NativeCurrencyDraft<Value> {
    private var amounts: [Currency: Value] = [:]

    private let isEmpty: (Value) -> Bool

    init(isEmpty: @escaping (Value) -> Bool) {
        self.isEmpty = isEmpty
    }

    init() where Value == String {
        self.init(isEmpty: { $0.isEmpty })
    }

    init() where Value == (String, String, String) {
        self.init(isEmpty: { $0.0.isEmpty && $0.1.isEmpty && $0.2.isEmpty })
    }

    mutating func change(from old: Currency?, to new: Currency?, current: Value, empty: Value) -> Value {
        guard old != new else { return current }
        if let old {
            amounts[old] = current
        } else if !isEmpty(current) {
            return current
        }
        if let new, let previous = amounts[new] { return previous }
        return old == nil ? current : empty
    }
}
