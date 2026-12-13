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
            "records": .array(book.eventRows.filter { ids.contains($0.id) }.map(rows.row)),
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
        let references = targets.map(LedgerWireEntityReference.init)
        let selected = Dictionary(grouping: references, by: \.kind).mapValues { Set($0.map(\.reference.id)) }
        var items: [NativeAgentJSON] = []
        for section in NativeAgentSection.all.sorted(by: { $0.name < $1.name }) {
            guard let kind = section.kind, let ids = selected[kind] else { continue }
            for entry in try section.entries(in: book, ids: ids) {
                items.append(["kind": .string(section.name), "value": entry.value])
            }
        }
        guard items.count == targets.count else {
            throw NativeAgentToolError(.unavailable, "The preview could not read each changed entity.")
        }
        return .array(items)
    }
}
