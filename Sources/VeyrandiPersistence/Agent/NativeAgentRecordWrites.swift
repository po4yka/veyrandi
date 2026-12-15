import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeAgentRecordWrites {
    static let rowLimit = NativeAgentWritePolicy.entityLimit

    static func add(
        _ arguments: NativeAgentJSON, read: FinancialEngineRead, agent: String, device: UUID, instant: Date
    ) throws(NativeAgentToolError) -> NativeAgentChange {
        let book = read.ledger
        let origin: LedgerEventOrigin
        do {
            origin = try LedgerEventOrigin(agent: agent)
        } catch {
            throw NativeAgentToolError(.unavailable, "The grant has no valid name.")
        }
        guard let rows = arguments["records"]?.items, (1...rowLimit).contains(rows.count) else {
            throw NativeAgentToolError(
                .invalid, "The field records holds 1 to \(rowLimit) rows.", items: ["records"])
        }
        var failures: [NativeAgentJSON] = []
        var drafts: [(draft: NativeEntryDraft, amounts: NativeEntryAmounts, allowed: Bool)] = []
        for (index, row) in rows.enumerated() {
            do throws(NativeAgentRowFailure) {
                let parsed = try NativeAgentEntryRow(row, book: book)
                var draft = parsed.draft
                draft.origin = origin
                drafts.append((draft, parsed.amounts, row["allowDuplicate"] == true))
            } catch {
                failures.append(error.json(row: index))
            }
        }
        guard failures.isEmpty else {
            throw NativeAgentToolError(.invalid, "Some rows are not valid. No row was added.", items: failures)
        }
        try requireNoDuplicates(drafts, book: book)
        var operations: [LedgerCommandOperation] = []
        var events: [EntityID<LedgerEvent>] = []
        for (index, entry) in drafts.enumerated() {
            do {
                let command = try NativeEntryPreparation.prepare(
                    entry.draft, amounts: entry.amounts, read: read, deviceID: device, instant: instant
                ).command
                operations += command.operations
                events.append(entry.draft.eventID)
            } catch {
                failures.append(NativeAgentRowFailure(field: "row", reason: "\(error)").json(row: index))
            }
        }
        guard failures.isEmpty else {
            throw NativeAgentToolError(.invalid, "Some rows are not valid. No row was added.", items: failures)
        }
        return NativeAgentChange(
            operations: operations, expected: [], detailed: true, events: events,
            allowedDuplicates: Set(drafts.filter(\.allowed).map { $0.draft.eventID.rawValue }))
    }

    private static func requireNoDuplicates(
        _ drafts: [(draft: NativeEntryDraft, amounts: NativeEntryAmounts, allowed: Bool)], book: LedgerBook
    ) throws(NativeAgentToolError) {
        var seen: [String: Int] = [:]
        var matches: [NativeAgentJSON] = []
        for (index, entry) in drafts.enumerated() {
            let draft = entry.draft
            let key = [
                draft.kind.rawValue, draft.source?.id.rawValue.uuidString ?? "",
                NativePersonalAPIRecords.dateText(draft.date), entry.amounts.amount.amount.canonicalString,
            ].joined(separator: "|")
            defer { if seen[key] == nil { seen[key] = index } }
            guard !entry.allowed else { continue }
            if let existing = NativeEntryDuplicate.match(draft, book: book) {
                matches.append(["row": .integer(index), "record": NativeAgentValue.id(existing.id.rawValue)])
            } else if let earlier = seen[key] {
                matches.append(["row": .integer(index), "sameAsRow": .integer(earlier)])
            }
        }
        guard matches.isEmpty else {
            throw NativeAgentToolError(
                .duplicate,
                "Some rows match a record or an earlier row by account, date, amount, and kind. No row was added. "
                    + "Remove them, or set allowDuplicate on a row that is a separate entry.", items: matches)
        }
    }

    static func update(
        _ arguments: NativeAgentJSON, book: LedgerBook, device: UUID, operation: UUID, instant: Date
    ) throws(NativeAgentToolError) -> NativeAgentChange {
        let records = try current(arguments, book: book)
        let change = try change(arguments["set"] ?? .null, book: book)
        let plan: NativeRecordEditPlan
        do {
            plan = try NativeRecordEdit.prepare(
                change, records: records.map { .init(spaceID: book.spaceID, id: $0.id) }, book: book,
                deviceID: device, operationID: operation, at: instant)
        } catch {
            throw NativeAgentToolError(.invalid, "The book does not accept this change: \(error).")
        }
        let refused = plan.skipped.filter { $0.value != .alreadySet }
        guard refused.isEmpty else {
            let items = refused.sorted { $0.key.rawValue.uuidString < $1.key.rawValue.uuidString }.map {
                ["record": NativeAgentValue.id($0.key.rawValue), "reason": .string("\($0.value)")] as NativeAgentJSON
            }
            throw NativeAgentToolError(
                .invalid, "Some records cannot take this change. No record was changed.", items: items)
        }
        guard let command = plan.command else { return .none }
        return NativeAgentChange(command, events: plan.changed.map(\.id))
    }

    private static func change(_ set: NativeAgentJSON, book: LedgerBook) throws(NativeAgentToolError)
        -> NativeRecordEditChange
    {
        func tags(_ field: String) throws(NativeAgentToolError) -> Set<ScopedReference<Tag>>? {
            guard let items = set[field]?.items else { return nil }
            var result: Set<ScopedReference<Tag>> = []
            for item in items {
                guard let id = item.text.flatMap(UUID.init(uuidString:)) else {
                    throw NativeAgentToolError(.invalid, "The field \(field) holds tag identifiers.", items: ["set"])
                }
                result.insert(.init(spaceID: book.spaceID, id: .init(id)))
            }
            return result
        }
        if let value = set["category"] {
            let id = try NativeAgentValue.uuid(set, "category")
            guard value == .null || id != nil else {
                throw NativeAgentToolError(.invalid, "The field category is an identifier or null.", items: ["set"])
            }
            return .category(id.map { .init(spaceID: book.spaceID, id: .init($0)) })
        }
        if let all = try tags("tags") { return .tags(all) }
        if let added = try tags("addTags") { return .addTags(added) }
        if let unit = try NativeAgentValue.uuid(set, "unit") {
            return .account(.init(spaceID: book.spaceID, id: .init(unit)))
        }
        throw NativeAgentToolError(
            .invalid, "The field set holds one of: category, tags, addTags, unit.", items: ["set"])
    }

    static func trash(
        _ arguments: NativeAgentJSON, book: LedgerBook, device: UUID, operation: UUID, instant: Date
    ) throws(NativeAgentToolError) -> NativeAgentChange {
        let records = try current(arguments, book: book)
        do {
            let command = try NativeRecordActions.trash(
                records.map { .init(spaceID: book.spaceID, id: $0.id) }, book: book, deviceID: device,
                operationID: operation, at: instant)
            var events: [EntityID<LedgerEvent>] = []
            for case .trashEvents(let ids, _) in command.operations { events += ids }
            return NativeAgentChange(command, events: events)
        } catch {
            throw NativeAgentToolError(.invalid, "The book does not accept this change: \(error).")
        }
    }

    static func restore(
        _ arguments: NativeAgentJSON, book: LedgerBook, device: UUID, operation: UUID, instant: Date
    ) throws(NativeAgentToolError) -> NativeAgentChange {
        guard let group = try NativeAgentValue.uuid(arguments, "trashGroup"),
            let entry = book.trash.first(where: { $0.group.id.rawValue == group })
        else {
            throw NativeAgentToolError(
                .invalid, "The field trashGroup is the identifier of a trash group of the book.",
                items: ["trashGroup"])
        }
        do {
            let command = try NativeRecordActions.restore(
                .init(spaceID: book.spaceID, id: entry.group.id), book: book, deviceID: device,
                operationID: operation, at: instant)
            return NativeAgentChange(command, events: entry.priorEvents.map(\.id))
        } catch {
            throw NativeAgentToolError(.invalid, "The book does not accept this change: \(error).")
        }
    }

    private static func current(_ arguments: NativeAgentJSON, book: LedgerBook) throws(NativeAgentToolError)
        -> [LedgerEvent]
    {
        guard let items = arguments["records"]?.items, (1...rowLimit).contains(items.count) else {
            throw NativeAgentToolError(
                .invalid, "The field records holds 1 to \(rowLimit) records.", items: ["records"])
        }
        var events: [LedgerEvent] = []
        var unknown: [NativeAgentJSON] = []
        var stale: [NativeAgentJSON] = []
        for item in items {
            guard let id = try NativeAgentValue.uuid(item, "id"), let revision = item["revision"]?.whole else {
                throw NativeAgentToolError(
                    .invalid, "Each record holds its id and its revision from the read.", items: ["records"])
            }
            guard let event = book.events.first(where: { $0.id.rawValue == id }), event.metadata.state.isActive
            else {
                unknown.append(NativeAgentValue.id(id))
                continue
            }
            if Int(clamping: event.metadata.revision.rawValue) != revision {
                stale.append(["record": NativeAgentValue.id(id), "revision": NativeAgentValue.revision(event.metadata)])
            }
            events.append(event)
        }
        guard unknown.isEmpty else {
            throw NativeAgentToolError(
                .invalid, "Some records are not active records of the book. They are unknown or in the trash.",
                items: unknown)
        }
        guard stale.isEmpty else {
            throw NativeAgentToolError(
                .conflict, "Some records have a different revision. Read them again. Nothing was changed.",
                items: stale)
        }
        return events
    }
}

struct NativeAgentRowFailure: Error {
    let field: String
    let reason: String

    func json(row: Int) -> NativeAgentJSON {
        ["row": .integer(row), "field": .string(field), "reason": .string(reason)]
    }
}
