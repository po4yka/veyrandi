import Foundation
import VeyrandiCore

struct MacEntryInput {
    let id = UUID()

    enum Submission {
        case saved, retained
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

    func availableSource(in units: [AccountUnit]) -> AccountUnit? {
        units.first { $0.id == source?.id }
    }
}
