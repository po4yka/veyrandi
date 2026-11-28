import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeAgentRecordFilter {
    static let defaultLimit = 50
    static let maximumLimit = 200

    let from: FinancialDate?
    let through: FinancialDate?
    let account: UUID?
    let category: UUID?
    let tag: UUID?
    let text: String?
    let limit: Int
    let after: (date: FinancialDate, id: String)?

    init(_ arguments: NativeAgentJSON) throws(NativeAgentToolError) {
        from = try NativeAgentValue.day(arguments, "from")
        through = try NativeAgentValue.day(arguments, "through")
        account = try NativeAgentValue.uuid(arguments, "account")
        category = try NativeAgentValue.uuid(arguments, "category")
        tag = try NativeAgentValue.uuid(arguments, "tag")
        text = arguments["text"]?.text.map { $0.lowercased() }.flatMap { $0.isEmpty ? nil : $0 }
        limit = try Self.limit(arguments["limit"])
        after = try Self.cursor(arguments["cursor"])
    }

    private static func limit(_ value: NativeAgentJSON?) throws(NativeAgentToolError) -> Int {
        guard let value, value != .null else { return defaultLimit }
        guard let limit = value.whole, (1...maximumLimit).contains(limit) else {
            throw NativeAgentToolError(
                .invalid, "The limit is a whole number from 1 to \(maximumLimit).", items: ["limit"])
        }
        return limit
    }

    private static func cursor(_ value: NativeAgentJSON?) throws(NativeAgentToolError)
        -> (date: FinancialDate, id: String)?
    {
        guard let value, value != .null else { return nil }
        guard let text = value.text, let data = Data(base64Encoded: text),
            let parts = String(data: data, encoding: .utf8)?.split(separator: "|"), parts.count == 2,
            let date = NativeAgentValue.day(String(parts[0])), UUID(uuidString: String(parts[1])) != nil
        else { throw NativeAgentToolError(.invalid, "The cursor is not a cursor of this tool.", items: ["cursor"]) }
        return (date, String(parts[1]))
    }

    static func cursor(after event: LedgerEvent) -> NativeAgentJSON {
        let text = "\(NativePersonalAPIRecords.dateText(event.dates.financialDate))|\(event.id.rawValue.uuidString)"
        return .string(Data(text.utf8).base64EncodedString())
    }
}

struct NativeAgentRecordRows {
    private let accounts: [EntityID<AccountUnit>: Account]
    private let categories: [EntityID<VeyrandiCore.Category>: String]
    private let counterparties: [EntityID<Counterparty>: String]
    private let tags: [EntityID<Tag>: String]

    init(_ book: LedgerBook) {
        let byID = Dictionary(book.accounts.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        accounts = Dictionary(
            book.units.compactMap { unit in byID[unit.account.id].map { (unit.id, $0) } },
            uniquingKeysWith: { first, _ in first })
        categories = Dictionary(
            book.catalog.categories.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        counterparties = Dictionary(
            book.catalog.counterparties.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        tags = Dictionary(book.catalog.tags.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
    }

    func page(_ events: [LedgerEvent], _ filter: NativeAgentRecordFilter) -> NativeAgentJSON {
        let ordered = events.filter { matches($0, filter) }.sorted(by: Self.newestFirst)
        let rest = filter.after.map { cursor in ordered.drop { !Self.follows($0, cursor) } } ?? ordered[...]
        let page = rest.prefix(filter.limit)
        var result: [String: NativeAgentJSON] = ["records": .array(page.map(row))]
        if rest.count > filter.limit, let last = page.last {
            result["cursor"] = NativeAgentRecordFilter.cursor(after: last)
        }
        return .object(result)
    }

    func row(_ event: LedgerEvent) -> NativeAgentJSON {
        [
            "id": NativeAgentValue.id(event.id.rawValue), "revision": NativeAgentValue.revision(event.metadata),
            "state": NativeAgentValue.state(event.metadata),
            "date": NativeAgentValue.date(event.dates.financialDate),
            "note": event.content.note.map { .string($0) } ?? .null,
            "excludedFromReports": .bool(event.content.annotations.excludedFromReports),
            "movements": .array(event.movements.map(movement)),
            "parts": .array(event.components.map { part($0, of: event) }),
            "tags": .array(
                event.content.tagLinks.map { link in
                    ["id": NativeAgentValue.id(link.tag.id.rawValue), "name": name(tags[link.tag.id])]
                }),
        ]
    }

    func review(_ event: LedgerEvent) -> NativeAgentReviewRecord {
        NativeAgentReviewRecord(
            note: event.content.note, date: event.dates.financialDate,
            amounts: event.movements.map { .init(account: accounts[$0.accountUnit.id]?.name, money: $0.amount) },
            categories: event.content.classifications.compactMap { $0.category.flatMap { categories[$0.id] } },
            tags: event.content.tagLinks.compactMap { tags[$0.tag.id] },
            counterparties: event.components.compactMap { $0.counterparty.flatMap { counterparties[$0.id] } },
            excluded: event.content.annotations.excludedFromReports, active: event.metadata.state.isActive)
    }

    private func movement(_ movement: AccountMovement) -> NativeAgentJSON {
        let account = accounts[movement.accountUnit.id]
        return [
            "unit": NativeAgentValue.id(movement.accountUnit.id.rawValue),
            "account": account.map { NativeAgentValue.id($0.id.rawValue) } ?? .null,
            "accountName": name(account?.name), "amount": .string(movement.amount.amount.canonicalString),
            "currency": .string(movement.amount.currency.code),
        ]
    }

    private func part(_ component: EventComponent, of event: LedgerEvent) -> NativeAgentJSON {
        let splits = event.content.classifications.filter { $0.component.id == component.id }
        return [
            "purpose": .string(component.purpose.rawValue),
            "amount": .string(component.amount.amount.canonicalString),
            "currency": .string(component.amount.currency.code),
            "counterparty": component.counterparty.map { NativeAgentValue.id($0.id.rawValue) } ?? .null,
            "counterpartyName": name(component.counterparty.flatMap { counterparties[$0.id] }),
            "categories": .array(
                splits.map { split in
                    [
                        "category": split.category.map { NativeAgentValue.id($0.id.rawValue) } ?? .null,
                        "categoryName": name(split.category.flatMap { categories[$0.id] }),
                        "amount": .string(split.amount.amount.canonicalString),
                    ]
                }),
        ]
    }

    private func name(_ value: String?) -> NativeAgentJSON { value.map { .string($0) } ?? .null }

    private func matches(_ event: LedgerEvent, _ filter: NativeAgentRecordFilter) -> Bool {
        let date = event.dates.financialDate
        guard event.metadata.state.isActive, filter.from.map({ date >= $0 }) ?? true,
            filter.through.map({ date <= $0 }) ?? true
        else { return false }
        guard links(of: event, match: filter) else { return false }
        guard let text = filter.text else { return true }
        return texts(of: event).contains { $0.lowercased().contains(text) }
    }

    private func links(of event: LedgerEvent, match filter: NativeAgentRecordFilter) -> Bool {
        if let account = filter.account,
            !event.movements.contains(where: { accounts[$0.accountUnit.id]?.id.rawValue == account })
        {
            return false
        }
        if let category = filter.category,
            !event.content.classifications.contains(where: { $0.category?.id.rawValue == category })
        {
            return false
        }
        if let tag = filter.tag, !event.content.tagLinks.contains(where: { $0.tag.id.rawValue == tag }) {
            return false
        }
        return true
    }

    private func texts(of event: LedgerEvent) -> [String] {
        [event.content.note].compactMap(\.self)
            + event.components.compactMap { $0.counterparty.flatMap { counterparties[$0.id] } }
            + event.content.classifications.compactMap { $0.category.flatMap { categories[$0.id] } }
    }

    private static func newestFirst(_ left: LedgerEvent, _ right: LedgerEvent) -> Bool {
        if left.dates.financialDate != right.dates.financialDate {
            return left.dates.financialDate > right.dates.financialDate
        }
        return left.id.rawValue.uuidString < right.id.rawValue.uuidString
    }

    private static func follows(_ event: LedgerEvent, _ cursor: (date: FinancialDate, id: String)) -> Bool {
        if event.dates.financialDate != cursor.date { return event.dates.financialDate < cursor.date }
        return event.id.rawValue.uuidString > cursor.id
    }
}
