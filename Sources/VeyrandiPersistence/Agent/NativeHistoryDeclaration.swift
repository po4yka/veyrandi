import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeHistoryStageInput: Decodable {
    struct Source: Decodable {
        let label, kind, account: String?
        let currency, firstMonth, lastMonth, openingBalance, closingBalance: String?
    }

    struct Account: Decodable {
        let key, name, currency, type: String?
    }

    struct Category: Decodable {
        let key, name: String?
    }

    struct Row: Decodable {
        let source, reference, date, kind, amount, currency, account: String?
        let toAccount, category, payee, note, quote: String?
        let inferred: [String]?
        let allowDuplicate: Bool?
    }

    struct Capital: Decodable {
        let date, currency, assets, liabilities, netWorth: String?
    }

    let sources: [Source]?
    let accounts: [Account]?
    let categories: [Category]?
    let rows: [Row]?
    let capital: [Capital]?
}

struct NativeHistoryDeclaration {
    let book: LedgerBook
    let others: [NativeHistoryContent]

    func apply(_ input: NativeHistoryStageInput, to header: inout NativeHistoryImport) throws(NativeAgentToolError) {
        for (index, account) in (input.accounts ?? []).enumerated() {
            let plan = try planned(account, field: "accounts[\(index)]")
            let name = NativeImportValues.key(plan.name)
            guard !header.accounts.contains(where: { $0.key != plan.key && NativeImportValues.key($0.name) == name })
            else {
                throw Self.invalid("accounts[\(index)].name", "The import already plans an account with this name.")
            }
            try merge(plan, into: &header.accounts, key: \.key, field: "accounts[\(index)]")
        }
        for (index, category) in (input.categories ?? []).enumerated() {
            let plan = try planned(category, field: "categories[\(index)]")
            try merge(plan, into: &header.categories, key: \.key, field: "categories[\(index)]")
        }
        for (index, source) in (input.sources ?? []).enumerated() {
            let value = try declared(source, header: header, field: "sources[\(index)]")
            try merge(value, into: &header.sources, key: \.label, field: "sources[\(index)]")
            let clash = others.flatMap(\.header.sources).first {
                $0.label == value.label && ($0.kind != value.kind || $0.account != value.account)
            }
            if clash != nil {
                throw Self.invalid("sources[\(index)]", "Another import uses this label for a different source.")
            }
        }
    }

    private func planned(_ input: NativeHistoryStageInput.Account, field: String) throws(NativeAgentToolError)
        -> NativeHistoryImport.PlannedAccount
    {
        guard let key = Self.label(input.key, 60, bytes: 240), UUID(uuidString: key) == nil else {
            throw Self.invalid(
                "\(field).key", "The key holds 1 to 60 characters, at most 240 bytes, and is not an identifier.")
        }
        guard let name = Self.label(input.name, 40, bytes: 160) else {
            throw Self.invalid("\(field).name", "The name holds 1 to 40 characters and at most 160 bytes.")
        }
        let taken = book.accounts.contains {
            $0.metadata.state.hasFinancialEffect && NativeImportValues.key($0.name) == NativeImportValues.key(name)
        }
        guard !taken else { throw Self.invalid("\(field).name", "An account of the book has this name.") }
        guard let code = input.currency?.uppercased(), Currency(isoCode: code) != nil else {
            throw Self.invalid("\(field).currency", "The currency is an ISO 4217 code.")
        }
        let type = input.type ?? AccountType.bank.rawValue
        guard AccountType(rawValue: type) != nil else {
            throw Self.invalid("\(field).type", "The type is bank, cash, savings, deposit, credit, or investment.")
        }
        return .init(key: key, name: name, currency: code, type: type)
    }

    private func planned(_ input: NativeHistoryStageInput.Category, field: String) throws(NativeAgentToolError)
        -> NativeHistoryImport.PlannedCategory
    {
        guard let key = Self.label(input.key, 60, bytes: 240), UUID(uuidString: key) == nil else {
            throw Self.invalid(
                "\(field).key", "The key holds 1 to 60 characters, at most 240 bytes, and is not an identifier.")
        }
        guard let name = Self.label(input.name, 40, bytes: 160) else {
            throw Self.invalid("\(field).name", "The name holds 1 to 40 characters and at most 160 bytes.")
        }
        let taken = book.catalog.categories.contains {
            $0.metadata.state.hasFinancialEffect && Self.same($0.name, name)
        }
        guard !taken else { throw Self.invalid("\(field).name", "A category of the book has this name.") }
        return .init(key: key, name: name)
    }

    private func declared(_ input: NativeHistoryStageInput.Source, header: NativeHistoryImport, field: String)
        throws(NativeAgentToolError) -> NativeHistoryImport.Source
    {
        guard let label = Self.label(input.label, LedgerEventImport.labelLimit, bytes: LedgerEventImport.labelBytes)
        else {
            throw Self.invalid("\(field).label", "The label holds 1 to 60 characters and at most 240 bytes.")
        }
        guard let kind = input.kind, LedgerEventImport.SourceKind(rawValue: kind) != nil else {
            throw Self.invalid("\(field).kind", "The kind is statement, message, receipt, or other.")
        }
        guard let account = input.account, Self.known(account, book: book, header: header) else {
            throw Self.invalid("\(field).account", "The account is an account of the book or a planned account.")
        }
        let currency = input.currency?.uppercased()
        if let currency, Currency(isoCode: currency) == nil {
            throw Self.invalid("\(field).currency", "The currency is an ISO 4217 code.")
        }
        try balances(input, currency: currency, field: field)
        try period(input, field: field)
        return .init(
            label: label, kind: kind, account: account, currency: currency, firstMonth: input.firstMonth,
            lastMonth: input.lastMonth,
            openingBalance: input.openingBalance, closingBalance: input.closingBalance)
    }

    private func balances(_ input: NativeHistoryStageInput.Source, currency: String?, field: String)
        throws(NativeAgentToolError)
    {
        for (name, value) in [("openingBalance", input.openingBalance), ("closingBalance", input.closingBalance)] {
            guard let value else { continue }
            guard currency != nil, ExactDecimal(exactly: value) != nil else {
                throw Self.invalid("\(field).\(name)", "A balance is a decimal string and needs the source currency.")
            }
        }
    }

    private func period(_ input: NativeHistoryStageInput.Source, field: String) throws(NativeAgentToolError) {
        let months = [input.firstMonth, input.lastMonth].compactMap(\.self)
        guard !months.isEmpty else { return }
        let parsed = months.compactMap(NativeHistoryMonth.init)
        guard parsed.count == 2, parsed[0] <= parsed[1] else {
            throw Self.invalid(
                "\(field).firstMonth", "The period is firstMonth and lastMonth in the form YYYY-MM, in this order.")
        }
    }

    private func merge<Value: Equatable>(
        _ value: Value, into values: inout [Value], key: (Value) -> String, field: String
    ) throws(NativeAgentToolError) {
        guard let prior = values.first(where: { key($0) == key(value) }) else {
            values.append(value)
            return
        }
        guard prior == value else { throw Self.invalid(field, "The import declares this key with other values.") }
    }

    static func known(_ account: String, book: LedgerBook, header: NativeHistoryImport) -> Bool {
        if let id = UUID(uuidString: account) {
            return book.accounts.contains { $0.id.rawValue == id && $0.metadata.state.isActive }
        }
        return header.accounts.contains { $0.key == account }
    }

    static func label(_ text: String?, _ limit: Int, bytes: Int) -> String? {
        text.flatMap { DomainText.label($0, maximumLength: limit) }.flatMap { $0.utf8.count <= bytes ? $0 : nil }
    }

    static func same(_ first: String, _ second: String) -> Bool {
        first.compare(second, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }

    static func invalid(_ field: String, _ message: String) -> NativeAgentToolError {
        NativeAgentToolError(.invalid, "The field \(field) is not valid. \(message)", items: [.string(field)])
    }
}

struct NativeHistoryMonth: Hashable, Comparable {
    let year: Int
    let month: Int

    init?(_ text: String) {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2, parts[0].count == 4, parts[1].count == 2, let year = Int(parts[0]),
            let month = Int(parts[1]), (1...12).contains(month), (1900...2100).contains(year)
        else { return nil }
        self.year = year
        self.month = month
    }

    init(_ date: FinancialDate) {
        year = date.year
        month = date.month
    }

    var text: String { String(format: "%04d-%02d", year, month) }

    var next: NativeHistoryMonth {
        month == 12 ? .init(year: year + 1, month: 1) : .init(year: year, month: month + 1)
    }

    private init(year: Int, month: Int) {
        self.year = year
        self.month = month
    }

    static func < (left: Self, right: Self) -> Bool { (left.year, left.month) < (right.year, right.month) }
}
