import Foundation
import VeyrandiCore

struct MacEntryInput {
    let id = UUID()

    enum Submission {
        case saved, recovery
    }

    mutating func release(submittedID: UUID) -> Bool {
        guard id == submittedID else { return false }
        self = MacEntryInput()
        return true
    }

    var source: AccountUnit?
    var account = ""
    var code = Currency.eur.code
    var amount = ""
    var note = ""
    var failed = false

    var hasExpenseDraft: Bool { source != nil && (!amount.isEmpty || !note.isEmpty) }

    mutating func beginExpense(from unit: AccountUnit?) {
        if !hasExpenseDraft { self = MacEntryInput(source: unit) }
    }

    func availableSource(in units: [AccountUnit]) -> AccountUnit? {
        units.first { $0.id == source?.id }
    }
}

struct MacWindowDrafts {
    private var inputs: [UUID: MacEntryInput] = [:]

    subscript(store: UUID) -> MacEntryInput {
        get { inputs[store] ?? MacEntryInput() }
        set { inputs[store] = newValue }
    }

    mutating func finish(in store: UUID) {
        inputs[store] = nil
    }
}
