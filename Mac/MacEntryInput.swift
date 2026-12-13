import VeyrandiCore

struct MacEntryInput {
    var source: AccountUnit?
    var account = ""
    var code = Currency.eur.code
    var amount = ""
    var note = ""

    var hasExpenseDraft: Bool { source != nil && (!amount.isEmpty || !note.isEmpty) }

    mutating func beginExpense(from unit: AccountUnit?) {
        if !hasExpenseDraft { self = MacEntryInput(source: unit) }
    }

    func availableSource(in units: [AccountUnit]) -> AccountUnit? {
        units.first { $0.id == source?.id }
    }
}

struct MacWindowDrafts {
    private var inputs: [SpaceID: MacEntryInput] = [:]

    subscript(space: SpaceID) -> MacEntryInput {
        get { inputs[space] ?? MacEntryInput() }
        set { inputs[space] = newValue }
    }

    mutating func finish(in space: SpaceID) {
        inputs[space] = nil
    }
}
