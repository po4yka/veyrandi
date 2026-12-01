import VeyrandiCore

struct MacEntryInput {
    var source: AccountUnit?
    var account = ""
    var code = Currency.eur.code
    var amount = ""
    var note = ""

    func availableSource(in units: [AccountUnit]) -> AccountUnit? {
        units.first { $0.id == source?.id }
    }
}
