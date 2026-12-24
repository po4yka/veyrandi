import Foundation
import VeyrandiApplication
import VeyrandiCore

public enum NativeAgentReadTools {
    static let listKinds = NativeAgentSection.all.filter { $0.kind != .event }.map(\.name)

    public static func tools(_ book: NativeAgentBook) -> [NativeAgentTool] {
        [overview(book), search(book), list(book), get(book)] + NativeAgentReportTools.tools(book)
    }

    private static func overview(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "overview", title: "Book overview",
            summary: "The accounts, each account unit with its currency, opening date, and balance today, the "
                + "number of records and entities, and the dates of the first and last record. Call this first: "
                + "the other tools take its identifiers. For net worth and debts use capital.",
            level: .read, effect: .read, input: ["type": "object", "additionalProperties": false],
            output: NativeAgentReadSchemas.overview
        ) { (_, _) async throws(NativeAgentToolError) in
            try overview(await book.read(), today: book.day())
        }
    }

    private static func search(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "search_records", title: "Search records",
            summary: "Active records, newest first. Filter by date range, account, category, tag, or text. "
                + "Returns at most 50 records, or the limit up to 200, and a cursor when more records match.",
            level: .read, effect: .read, input: NativeAgentReadSchemas.searchInput,
            output: NativeAgentReadSchemas.searchOutput
        ) { (arguments, _) async throws(NativeAgentToolError) in
            let filter = try NativeAgentRecordFilter(arguments)
            let ledger = try await book.read().ledger
            return NativeAgentRecordRows(ledger).page(ledger.events, filter)
        }
    }

    private static func list(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "list", title: "List entities",
            summary: "All entities of one kind in the canonical form, with identifier and revision. "
                + "With a grant that can write, example is an operation for apply that adds an entity of this "
                + "kind, and choices gives the values that a field accepts. "
                + "The kind trash returns the trash groups. Records come from search_records.",
            level: .read, effect: .read, input: NativeAgentReadSchemas.kindInput(listKinds, id: false),
            output: NativeAgentReadSchemas.listOutput
        ) { (arguments, level) async throws(NativeAgentToolError) in
            let kind = try kind(arguments, among: listKinds)
            let read = try await book.read()
            let items = try kind.entries(in: read.ledger)
            var reply: [String: NativeAgentJSON] = [
                "kind": .string(kind.name), "items": .array(items.map(\.value)),
            ]
            guard .propose <= level else { return .object(reply) }
            do {
                reply["example"] = try NativeAgentExample(
                    read: read, device: book.device, today: book.day(), instant: book.now()
                ).operation(for: kind.name)
            } catch {
                NativeFailureLog.record("Agent entity example", error)
            }
            if reply["example"] != nil { reply["choices"] = NativeAgentExample.choices[kind.name] }
            return .object(reply)
        }
    }

    private static func get(_ book: NativeAgentBook) -> NativeAgentTool {
        let kinds = listKinds + ["events"]
        return NativeAgentTool(
            name: "get", title: "Get one entity",
            summary: "One entity in the canonical form by kind and identifier, with its current revision. Use it "
                + "before a change of one entity and after a conflict. The kind events returns a record. For all "
                + "entities of a kind use list, and to find records use search_records.",
            level: .read, effect: .read, input: NativeAgentReadSchemas.kindInput(kinds, id: true),
            output: NativeAgentReadSchemas.getOutput
        ) { (arguments, _) async throws(NativeAgentToolError) in
            let kind = try kind(arguments, among: kinds)
            guard let id = try NativeAgentValue.uuid(arguments, "id") else {
                throw NativeAgentToolError(.invalid, "The field id is required.", items: ["id"])
            }
            guard let item = try kind.entries(in: await book.read().ledger, ids: [id]).first else {
                throw NativeAgentToolError(
                    .invalid, "The book holds no entity of the kind \(kind.name) with the identifier \(id.uuidString).",
                    items: [NativeAgentValue.id(id)])
            }
            return ["kind": .string(kind.name), "item": item.value]
        }
    }

    private static func kind(_ arguments: NativeAgentJSON, among kinds: [String]) throws(NativeAgentToolError)
        -> NativeAgentSection
    {
        guard let name = arguments["kind"]?.text, kinds.contains(name),
            let kind = NativeAgentSection.all.first(where: { $0.name == name })
        else {
            throw NativeAgentToolError(
                .invalid, "The field kind is one of: \(kinds.joined(separator: ", ")).", items: ["kind"])
        }
        return kind
    }

    static func overview(_ read: FinancialEngineRead, today: FinancialDate) throws(NativeAgentToolError)
        -> NativeAgentJSON
    {
        let book = read.ledger
        let balances: [ScopedReference<AccountUnit>: BalanceBasis]
        do {
            balances = try read.balances(asOf: today)
        } catch {
            throw NativeAgentToolError(.unavailable, "The balances could not be calculated.")
        }
        let active = book.events.filter { $0.metadata.state.isActive }.map(\.dates.financialDate)
        return [
            "book": NativeAgentValue.id(book.spaceID.rawValue), "today": NativeAgentValue.date(today),
            "accounts": .array(book.accounts.map(account)),
            "balances": .array(
                book.units.map { unit in
                    balance(of: unit, in: book, basis: balances[.init(spaceID: book.spaceID, id: unit.id)])
                }),
            "counts": [
                "records": .integer(active.count), "categories": .integer(book.catalog.categories.count),
                "tags": .integer(book.catalog.tags.count),
                "counterparties": .integer(book.catalog.counterparties.count),
                "trashGroups": .integer(book.trash.count),
            ],
            "firstRecord": active.min().map(NativeAgentValue.date) ?? .null,
            "lastRecord": active.max().map(NativeAgentValue.date) ?? .null,
        ]
    }

    private static func account(_ account: Account) -> NativeAgentJSON {
        [
            "id": NativeAgentValue.id(account.id.rawValue), "name": .string(account.name),
            "type": .string("\(account.type)"), "revision": NativeAgentValue.revision(account.metadata),
            "state": NativeAgentValue.state(account.metadata),
        ]
    }

    static func balance(of unit: AccountUnit, in book: LedgerBook, basis: BalanceBasis?) -> NativeAgentJSON {
        let opening = book.openings.first { $0.accountUnit.id == unit.id && $0.metadata.state.isActive }
        var row: [String: NativeAgentJSON] = [
            "unit": NativeAgentValue.id(unit.id.rawValue), "account": NativeAgentValue.id(unit.account.id.rawValue),
            "currency": .string(unit.currency.code), "state": NativeAgentValue.state(unit.metadata),
            "openingDate": opening.map { NativeAgentValue.date($0.date) } ?? .null,
        ]
        switch basis {
        case .anchored(let money):
            row["balance"] = .string(money.amount.canonicalString)
            row["basis"] = "anchored"
        case .unknownBeforeOpening: row["basis"] = "before-opening"
        case .unavailableOpening, nil: row["basis"] = "no-opening"
        }
        return .object(row)
    }
}
