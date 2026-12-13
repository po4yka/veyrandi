import Foundation
import SwiftData
import VeyrandiCore

@Model
final class StoredLedgerRecord {
    #Unique<StoredLedgerRecord>([\.spaceID, \.section, \.rowKey])
    var spaceID: UUID
    var section: String
    var rowKey: String
    var position: Int
    var payload: Data
    var expandedSize: Int

    init(spaceID: UUID, section: String, rowKey: String, position: Int, payload: Data) {
        self.spaceID = spaceID
        self.section = section
        self.rowKey = rowKey
        self.position = position
        let packed = LedgerHistoryPayload.pack(payload, section: section)
        self.payload = packed.bytes
        expandedSize = packed.expandedSize
    }
}

@Model
final class StoredLedgerHead {
    @Attribute(.unique) var spaceID: UUID
    var generation: UInt64
    var token: UUID
    var syncSnapshot: Data?
    var preparedTransfer: Data?
    var orders: Data
    var rejectedCommands = Data()
    var newestOrder: UInt64
    var rowCount: Int

    init(spaceID: UUID) {
        self.spaceID = spaceID
        generation = 0
        token = UUID()
        orders = Data()
        newestOrder = 0
        rowCount = 0
    }
}

enum LedgerRows {
    static var schema: Schema {
        Schema([StoredLedgerHead.self, StoredLedgerRecord.self, StoredLocalLedgerIdentity.self])
    }

    static func emptyBook(_ spaceID: SpaceID, in context: ModelContext) throws -> LedgerBook {
        let space = spaceID.rawValue
        let descriptor = FetchDescriptor<StoredLedgerRecord>(predicate: #Predicate { $0.spaceID == space })
        guard try context.fetchCount(descriptor) == 0 else { throw LedgerPersistenceError.invalidArchive }
        return try LedgerBook(spaceID: spaceID)
    }

    static func read(_ header: StoredLedgerHead, in context: ModelContext) throws -> LedgerBook {
        let space = header.spaceID
        let rows = try context.fetch(
            FetchDescriptor<StoredLedgerRecord>(
                predicate: #Predicate { $0.spaceID == space }, sortBy: [SortDescriptor(\.position)]))
        guard rows.count == header.rowCount else { throw LedgerPersistenceError.invalidArchive }
        return try LedgerWireBook(header, rows: rows).value()
    }

    static func write(
        _ book: LedgerBook, replacing old: LedgerBook, header: StoredLedgerHead, in context: ModelContext,
        committed command: LedgerCommand? = nil
    ) throws {
        let writer = LedgerRowWriter(header: header, context: context)
        try writer.updateIDs(
            "purgedEvents", old.execution.purgedEventIDs.map(\.rawValue), book.execution.purgedEventIDs.map(\.rawValue))
        try writer.updateIDs(
            "purgedOperations", Array(old.execution.purgedOperationIDs), Array(book.execution.purgedOperationIDs))
        try writer.update("accounts", old.accounts, book.accounts, LedgerWireAccount.init)
        try writer.update("units", old.units, book.units, LedgerWireUnit.init)
        try writer.update("openings", old.openings, book.openings, LedgerWireOpening.init)
        try writer.events(from: old, to: book, command: command)
        try writer.update("reconciliations", old.reconciliations, book.reconciliations, LedgerWireReconciliation.init)
        try writer.update("categories", old.catalog.categories, book.catalog.categories, LedgerWireCategory.init)
        try writer.update("tags", old.catalog.tags, book.catalog.tags, LedgerWireTag.init)
        try writer.update("places", old.catalog.places, book.catalog.places, LedgerWirePlace.init)
        try writer.update("rules", old.catalog.rules, book.catalog.rules, LedgerWireRule.init)
        try writer.update("templates", old.catalog.templates, book.catalog.templates, LedgerWireTemplate.init)
        try writer.update(
            "counterparties", old.catalog.counterparties, book.catalog.counterparties, LedgerWireCounterparty.init)
        try writer.update("debts", old.capital.debts, book.capital.debts, LedgerWireDebtPlan.init)
        try writer.update("assets", old.capital.assets, book.capital.assets, LedgerWireInvestmentAsset.init)
        try writer.update("holdings", old.capital.holdings, book.capital.holdings, LedgerWireInvestmentHolding.init)
        try writer.update("noncash", old.capital.noncash, book.capital.noncash, LedgerWireNoncashPosition.init)
        try writer.update(
            "capitalSnapshots", old.capital.snapshots, book.capital.snapshots, LedgerWireCapitalSnapshot.init)
        try writer.update(
            "subscriptions", old.planning.subscriptions, book.planning.subscriptions, LedgerWireSubscription.init)
        try writer.update(
            "repeatingPayments", old.planning.repeatingPayments, book.planning.repeatingPayments,
            LedgerWireRepeatingPayment.init)
        try writer.update("budgets", old.planning.budgets, book.planning.budgets, LedgerWireBudget.init)
        try writer.update("targets", old.planning.targets, book.planning.targets, LedgerWireFundingTarget.init)
        try writer.update("goals", old.planning.goals, book.planning.goals, LedgerWireGoal.init)
        try writer.update(
            "allocations", old.planning.allocations, book.planning.allocations, LedgerWireFundingAllocation.init)
        try writer.update("uses", old.planning.uses, book.planning.uses, LedgerWireFundingUse.init)
        try writer.update(
            "reassignments", old.planning.reassignments, book.planning.reassignments, LedgerWireFundingReassignment.init
        )
        try writer.update(
            "importedReceipts", old.execution.importedReceipts, book.execution.importedReceipts,
            LedgerWireImportedReceipt.init)
        try writer.identified(
            "journal", (old.execution.journalRows, book.execution.journalRows), appendOnly: command != nil,
            key: { $0.command.identity.operationID }, LedgerWireJournal.init)
        try writer.update("trash", old.trash, book.trash, LedgerWireTrash.init)
        try writer.update(
            "revisions", old.execution.revisionRows, book.execution.revisionRows,
            from: command == nil ? 0 : old.execution.revisionRows.count,
            LedgerWireRevision.init)
        header.generation = book.generation.rawValue
        header.token = UUID()
    }
}

private struct LedgerRowWriter {
    let header: StoredLedgerHead
    let context: ModelContext
    let encoder = JSONEncoder()

    func events(from old: LedgerBook, to book: LedgerBook, command: LedgerCommand?) throws {
        let addedEvents = book.eventRows.count - old.eventRows.count
        if addedEvents == 0, let command, command.operations.count == 1,
            case .event(let event) = command.operations[0], let offset = old.position(of: event.id),
            offset == book.position(of: event.id)
        {
            let row = try stored("events", id: event.id.rawValue)
            guard row.position == offset else { throw LedgerPersistenceError.invalidArchive }
            let packed = LedgerHistoryPayload.pack(
                try encoder.encode(LedgerWireEvent(book.eventRows[offset])), section: "events")
            row.payload = packed.bytes
            row.expandedSize = packed.expandedSize
            return
        }
        let appendedEvents =
            command.map { command in
                addedEvents == command.operations.count
                    && command.operations.allSatisfy {
                        if case .event = $0 { true } else { false }
                    }
            } ?? false
        try identified(
            "events", (old.eventRows, book.eventRows), appendOnly: appendedEvents,
            key: { $0.id.rawValue }, LedgerWireEvent.init)
    }

    func stored(_ section: String, id: UUID) throws -> StoredLedgerRecord {
        let space = header.spaceID
        let name = id.uuidString
        let rows = try context.fetch(
            FetchDescriptor<StoredLedgerRecord>(
                predicate: #Predicate { $0.spaceID == space && $0.section == section && $0.rowKey == name }))
        guard rows.count == 1, let row = rows.first else { throw LedgerPersistenceError.invalidArchive }
        return row
    }

    func identified<Value, Wire: Encodable>(
        _ section: String, _ change: (LedgerPages<Value>, LedgerPages<Value>), appendOnly: Bool,
        key: (Value) -> UUID, _ wire: (Value) throws -> Wire
    ) throws {
        let space = header.spaceID
        let (before, after) = change
        let start = appendOnly ? before.count : 0
        guard start <= after.count else { throw LedgerPersistenceError.invalidArchive }
        var previous: [UUID: Int] = [:]
        if !appendOnly {
            for (offset, item) in before.enumerated() { previous[key(item)] = offset }
        }
        for position in start..<after.count {
            let item = after[position]
            let id = key(item)
            if let offset = previous.removeValue(forKey: id) {
                let changed = before[offset] != item
                guard changed || position != offset else { continue }
                let row = try stored(section, id: id)
                row.position = position
                if changed {
                    let packed = LedgerHistoryPayload.pack(try encoder.encode(wire(item)), section: section)
                    row.payload = packed.bytes
                    row.expandedSize = packed.expandedSize
                }
            } else {
                context.insert(
                    StoredLedgerRecord(
                        spaceID: space, section: section, rowKey: id.uuidString, position: position,
                        payload: try encoder.encode(wire(item))))
                header.rowCount += 1
            }
        }
        for id in previous.keys {
            context.delete(try stored(section, id: id))
            header.rowCount -= 1
        }
    }

    func updateIDs(_ section: String, _ old: [UUID], _ new: [UUID]) throws {
        guard Set(old) != Set(new) else { return }
        let previous = old.sorted { $0.uuidString < $1.uuidString }
        let current = new.sorted { $0.uuidString < $1.uuidString }
        try update(section, previous, current) { $0 }
    }

    func update<Rows: RandomAccessCollection, Wire: Encodable>(
        _ section: String, _ before: Rows, _ after: Rows, from position: Int = 0, _ wire: (Rows.Element) throws -> Wire
    ) throws where Rows.Index == Int, Rows.Element: Equatable {
        let space = header.spaceID
        for position in position..<max(before.count, after.count) {
            let hadValue = position < before.count
            let hasValue = position < after.count
            if hadValue && hasValue && before[position] == after[position] { continue }
            let payload = try hasValue ? encoder.encode(wire(after[position])) : nil
            if hadValue {
                let rows = try context.fetch(
                    FetchDescriptor<StoredLedgerRecord>(
                        predicate: #Predicate {
                            $0.spaceID == space && $0.section == section && $0.position == position
                        }))
                guard rows.count == 1, let row = rows.first else { throw LedgerPersistenceError.invalidArchive }
                if let payload {
                    let packed = LedgerHistoryPayload.pack(payload, section: section)
                    row.payload = packed.bytes
                    row.expandedSize = packed.expandedSize
                } else {
                    context.delete(row)
                    header.rowCount -= 1
                }
            } else if let payload {
                context.insert(
                    StoredLedgerRecord(
                        spaceID: space, section: section, rowKey: String(position), position: position, payload: payload
                    ))
                header.rowCount += 1
            }
        }
    }
}

extension StoredLedgerRecord {
    fileprivate func decode<Value: Decodable>(at offset: Int, decoder: JSONDecoder, key: ((Value) -> UUID)?) throws
        -> Value
    {
        guard position == offset else { throw LedgerPersistenceError.invalidArchive }
        let json = try LedgerHistoryPayload.unpack(payload, expandedSize: expandedSize, section: section)
        let value = try decoder.decode(Value.self, from: json)
        guard rowKey == (key?(value).uuidString ?? String(position)) else {
            throw LedgerPersistenceError.invalidArchive
        }
        return value
    }
}

extension LedgerWireBook {
    init(_ header: StoredLedgerHead, rows: [StoredLedgerRecord]) throws {
        let grouped = Dictionary(grouping: rows, by: \.section)
        var consumed = 0
        let decoder = JSONDecoder()
        func read<Value: Decodable>(_ section: String, key: ((Value) -> UUID)? = nil) throws -> [Value] {
            let selected = grouped[section] ?? []
            consumed += selected.count
            return try selected.enumerated().map { position, row in
                try row.decode(at: position, decoder: decoder, key: key)
            }
        }
        format = "veyrandi-local-ledger"
        space = header.spaceID
        generation = header.generation
        purgedEvents = try read("purgedEvents")
        purgedOperations = try read("purgedOperations")
        accounts = try read("accounts")
        units = try read("units")
        openings = try read("openings")
        events = try read("events") { $0.id }
        reconciliations = try read("reconciliations")
        categories = try read("categories")
        tags = try read("tags")
        places = try read("places")
        rules = try read("rules")
        templates = try read("templates")
        counterparties = try read("counterparties")
        debts = try read("debts")
        assets = try read("assets")
        holdings = try read("holdings")
        noncash = try read("noncash")
        capitalSnapshots = try read("capitalSnapshots")
        subscriptions = try read("subscriptions")
        repeatingPayments = try read("repeatingPayments")
        budgets = try read("budgets")
        targets = try read("targets")
        goals = try read("goals")
        allocations = try read("allocations")
        uses = try read("uses")
        reassignments = try read("reassignments")
        importedReceipts = try read("importedReceipts")
        journal = try read("journal") { $0.identity.operation }
        trash = try read("trash")
        revisions = try read("revisions")
        guard consumed == rows.count else { throw LedgerPersistenceError.invalidArchive }
    }
}
