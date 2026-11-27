import Foundation
import VeyrandiCore

enum NativeAgentWritePreview {
    static func targets(of application: LedgerCommandApplication, for tool: String) -> [LedgerEntityReference] {
        guard tool == "apply", case .committed(let affected) = application.result.outcome else { return [] }
        return affected
    }

    static func result(
        operation: UUID, book: LedgerBook, events: [EntityID<LedgerEvent>], targets: [LedgerEntityReference],
        today: FinancialDate
    ) throws(NativeAgentToolError) -> NativeAgentJSON {
        let balances: [LedgerUnitBalance]
        do {
            balances = try book.balances(asOf: today)
        } catch {
            throw NativeAgentToolError(.unavailable, "The balances could not be calculated.")
        }
        let byUnit = Dictionary(uniqueKeysWithValues: balances.map { ($0.unit.id, $0.basis) })
        let ids = Set(events)
        let rows = NativeAgentRecordRows(book)
        var fields: [String: NativeAgentJSON] = [
            "operation": NativeAgentValue.id(operation), "status": "preview",
            "records": .array(book.events.filter { ids.contains($0.id) }.map(rows.row)),
            "balances": .array(
                book.units.map { NativeAgentReadTools.balance(of: $0, in: book, basis: byUnit[$0.id]) }),
        ]
        if !targets.isEmpty { fields["entities"] = try entities(targets, in: book) }
        if let group = book.trash.first(where: { $0.group.removalCommand.id.rawValue == operation }) {
            fields["trashGroup"] = NativeAgentValue.id(group.group.id.rawValue)
        }
        return .object(fields)
    }

    private static func entities(_ targets: [LedgerEntityReference], in book: LedgerBook)
        throws(NativeAgentToolError) -> NativeAgentJSON
    {
        let canonical = try NativeAgentReadTools.canonical(book)
        var selected: [String: Set<NativeAgentJSON>] = [:]
        for target in targets.map(LedgerWireEntityReference.init) {
            guard let section = sections[target.kind] else {
                throw NativeAgentToolError(.unavailable, "An entity of the preview could not be read.")
            }
            selected[section, default: []].insert(NativeAgentValue.id(target.reference.id))
        }
        var items: [NativeAgentJSON] = []
        for section in selected.keys.sorted() {
            guard let identifiers = selected[section], let values = canonical[section]?.items else { continue }
            for value in values {
                let entity = section == "debts" ? value["debt"] : value
                guard let id = entity?["id"], identifiers.contains(id) else { continue }
                items.append(["kind": .string(section), "value": value])
            }
        }
        guard items.count == targets.count else {
            throw NativeAgentToolError(.unavailable, "The preview could not read each changed entity.")
        }
        return .array(items)
    }

    private static let sections: [LedgerWireEntityReference.Kind: String] = [
        .account: "accounts", .unit: "units", .opening: "openings", .event: "events", .category: "categories",
        .tag: "tags", .place: "places", .rule: "rules", .template: "templates", .counterparty: "counterparties",
        .reconciliation: "reconciliations", .budget: "budgets", .repeatingPayment: "repeatingPayments",
        .fundingTarget: "targets", .goal: "goals", .debt: "debts", .asset: "assets", .assetPosition: "holdings",
        .noncashPosition: "noncash", .capitalSnapshot: "capitalSnapshots",
    ]
}
