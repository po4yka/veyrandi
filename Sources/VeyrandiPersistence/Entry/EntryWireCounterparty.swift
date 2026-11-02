import VeyrandiCore

enum EntryWireCounterparty: Codable {
    case unassigned, selected(LedgerWireReference)
    init(_ value: ScopedReference<Counterparty>?) {
        if let value { self = .selected(.init(value)) } else { self = .unassigned }
    }
    var reference: ScopedReference<Counterparty>? {
        switch self {
        case .unassigned: nil
        case .selected(let value): value.value()
        }
    }
}
