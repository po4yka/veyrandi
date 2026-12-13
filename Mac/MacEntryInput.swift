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

    mutating func switchBook(from previous: UUID?, to next: UUID?, failedInputs: inout [UUID: MacEntryInput]) {
        if failed, let previous { failedInputs[previous] = self }
        self = next.flatMap { failedInputs.removeValue(forKey: $0) } ?? MacEntryInput()
    }

    func availableSource(in units: [AccountUnit]) -> AccountUnit? {
        units.first { $0.id == source?.id }
    }
}
