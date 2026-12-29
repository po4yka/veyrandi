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

    var account = ""
    var code = Currency.eur.code
    var amount = ""
    var type = AccountType.bank
    var date = Date()
    var failed = false

    var openingText: String {
        let text = amount.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? "0" : text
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
