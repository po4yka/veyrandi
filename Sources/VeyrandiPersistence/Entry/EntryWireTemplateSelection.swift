import VeyrandiCore

enum EntryWireInputCurrency: Codable {
    case unassigned, selected(String)
    init(_ value: Currency?) {
        if let value { self = .selected(value.code) } else { self = .unassigned }
    }
    func value() throws -> Currency? {
        switch self {
        case .unassigned: nil
        case .selected(let code): try Currency(code: code)
        }
    }
}

enum EntryWireTemplateSelection: Codable {
    case unassigned, selected(LedgerWireTemplate)
    init(_ value: EntryTemplate?) {
        if let value { self = .selected(.init(value)) } else { self = .unassigned }
    }
    func value() throws -> EntryTemplate? {
        switch self {
        case .unassigned: nil
        case .selected(let value): try value.value()
        }
    }
}
