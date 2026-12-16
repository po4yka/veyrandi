import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeAgentApply {
    static let operationLimit = NativeAgentWritePolicy.entityLimit

    static let kinds = [
        "account", "unit", "opening", "event", "reconciliation", "category", "tag", "place", "rule", "template",
        "reorderCategories", "reorderAccounts", "counterparty", "budget", "repeatingPayment", "fundingTarget",
        "goal", "debt", "investmentAsset", "investmentHolding", "noncashPosition", "capitalSnapshot",
    ]

    static let refused = [
        "reviewedSubscription", "reviewedInvestmentOpening", "reviewedInvestmentTrade",
        "reviewedInvestmentReversal", "reviewedInvestmentAction", "reviewedInvestmentActionReversal",
        "reviewedDebtSettlement", "reviewedDebtSettlementChange", "receivedCashAssignment", "reviewedFundingUse",
        "reviewedPlanFundingUse", "reviewedFundingProposal", "reviewedFundingMove", "reviewedGoalRelease",
        "trashEvents", "restore",
    ]

    static func change(_ arguments: NativeAgentJSON, book: LedgerBook, agent: String, device: UUID, instant: Date)
        throws(NativeAgentToolError) -> NativeAgentChange
    {
        guard let items = arguments["operations"]?.items, (1...operationLimit).contains(items.count) else {
            throw NativeAgentToolError(
                .invalid, "The field operations holds 1 to \(operationLimit) operations.", items: ["operations"])
        }
        var wires: [LedgerWireOperation] = []
        for (index, item) in items.enumerated() {
            wires.append(try wire(item, index: index, book: book, agent: agent, instant: instant))
        }
        let operations = try values(wires, book: book)
        let targets: [LedgerEntityReference]
        do {
            targets = try book.commandTargets(
                LedgerCommand(
                    identity: .init(payloadDigest: "targets"), operations: operations, authorDeviceID: device))
        } catch {
            throw NativeAgentToolError(.invalid, "The book does not accept this change: \(error).")
        }
        try requireRevisions(items, operations, book: book)
        let expected = targets.compactMap { target in
            book.metadata(for: target).map { ExpectedLedgerRevision(target: target, revision: $0.revision) }
        }
        var events: [EntityID<LedgerEvent>] = []
        for case .event(let event) in operations { events.append(event.id) }
        return NativeAgentChange(
            operations: operations, expected: expected, detailed: true, events: events, entities: operations.count)
    }

    private static func wire(_ item: NativeAgentJSON, index: Int, book: LedgerBook, agent: String, instant: Date)
        throws(NativeAgentToolError) -> LedgerWireOperation
    {
        guard let kind = item["kind"]?.text, var value = item["value"] else {
            throw failure(.invalid, index, "kind", "Each operation holds a kind and a value.")
        }
        guard kinds.contains(kind) else {
            guard refused.contains(kind) else {
                throw failure(.invalid, index, "kind", "The kind is one of: \(kinds.joined(separator: ", ")).")
            }
            throw failure(
                .unsupported, index, kind,
                "The kind \(kind) is not for apply. A review flow of the app makes it, or a record tool does.")
        }
        switch kind {
        case "reorderCategories":
            value = try order(value, index: index) {
                book.metadata(for: .category(.init(spaceID: book.spaceID, id: .init($0))))
            }
        case "reorderAccounts":
            value = try order(value, index: index) {
                book.metadata(for: .account(.init(spaceID: book.spaceID, id: .init($0))))
            }
        default: break
        }
        value = try filled(value, index: index, book: book, instant: instant)
        if kind == "event", case .object(var fields) = value {
            fields["origin"] = ["agent": .string(agent)]
            value = .object(fields)
        }
        do {
            return try JSONDecoder().decode(
                LedgerWireOperation.self, from: NativeAgentJSON.object([kind: ["_0": value]]).encoded())
        } catch let error as DecodingError {
            throw failure(.invalid, index, path(error), reason(error, kind: kind))
        } catch {
            throw failure(.invalid, index, "value", "The value could not be read.")
        }
    }

    private static func filled(_ value: NativeAgentJSON, index: Int, book: LedgerBook, instant: Date)
        throws(NativeAgentToolError) -> NativeAgentJSON
    {
        if case .object(var fields) = value {
            if fields["id"] == nil { fields["id"] = NativeAgentValue.id(UUID()) }
            if fields["metadata"] == nil {
                do {
                    let fresh = try RecordMetadata(spaceID: book.spaceID, createdAt: instant)
                    fields["metadata"] = try JSONDecoder().decode(
                        NativeAgentJSON.self, from: JSONEncoder().encode(LedgerWireMetadata(fresh)))
                } catch {
                    throw failure(.invalid, index, "value", "The record metadata could not be made.")
                }
            }
            return .object(fields)
        }
        return value
    }

    private static func order(
        _ value: NativeAgentJSON, index: Int, metadata: (UUID) -> RecordMetadata?
    ) throws(NativeAgentToolError) -> NativeAgentJSON {
        guard let items = value.items else {
            throw failure(.invalid, index, "value", "A reorder needs a list of entities with id and revision.")
        }
        var identifiers: [NativeAgentJSON] = []
        for item in items {
            guard let id = item["id"]?.text.flatMap(UUID.init(uuidString:)), let sent = item["revision"]?.whole else {
                throw failure(
                    .invalid, index, "value", "Each reordered entity needs its id and revision from the read.")
            }
            let current = metadata(id).map(NativeAgentValue.revision)
            guard current == .integer(sent) else {
                throw NativeAgentToolError(
                    .conflict, "A reordered entity changed. Read the order again.",
                    items: [
                        ["operation": .integer(index), "id": NativeAgentValue.id(id), "revision": current ?? .null]
                    ])
            }
            identifiers.append(NativeAgentValue.id(id))
        }
        return .array(identifiers)
    }

    private static func values(_ wires: [LedgerWireOperation], book: LedgerBook) throws(NativeAgentToolError)
        -> [LedgerCommandOperation]
    {
        var units = Dictionary(book.units.map { ($0.id.rawValue, $0) }, uniquingKeysWith: { first, _ in first })
        for (index, wire) in wires.enumerated() {
            guard case .unit(let unit) = wire else { continue }
            do {
                let value = try unit.value()
                units[value.id.rawValue] = value
            } catch {
                throw failure(.invalid, index, "value", "\(error)")
            }
        }
        var operations: [LedgerCommandOperation] = []
        for (index, wire) in wires.enumerated() {
            do {
                let operation = try wire.value(units: units)
                if case .event(let event) = operation, event.isBilateralSide {
                    throw failure(
                        .unsupported, index, "event", "One side of a transfer between two books is not for apply.")
                }
                operations.append(operation)
            } catch let error as NativeAgentToolError {
                throw error
            } catch {
                throw failure(.invalid, index, "value", "\(error)")
            }
        }
        return operations
    }

    private static func requireRevisions(
        _ items: [NativeAgentJSON], _ operations: [LedgerCommandOperation], book: LedgerBook
    ) throws(NativeAgentToolError) {
        var missing: [NativeAgentJSON] = []
        var stale: [NativeAgentJSON] = []
        for (index, operation) in operations.enumerated() {
            guard let target = operation.directTarget, let current = book.metadata(for: target) else { continue }
            let revision = NativeAgentValue.revision(current)
            guard let sent = items[index]["revision"], sent != .null else {
                missing.append(["operation": .integer(index), "revision": revision])
                continue
            }
            if sent != revision { stale.append(["operation": .integer(index), "revision": revision]) }
        }
        guard missing.isEmpty else {
            throw NativeAgentToolError(
                .invalid, "An operation on an existing entity holds the revision of that entity from the read.",
                items: missing)
        }
        guard stale.isEmpty else {
            throw NativeAgentToolError(
                .conflict, "Some entities have a different revision. Read them again. Nothing was changed.",
                items: stale)
        }
    }

    private static func failure(_ code: NativeAgentToolError.Code, _ index: Int, _ field: String, _ reason: String)
        -> NativeAgentToolError
    {
        NativeAgentToolError(
            code, "Operation \(index) is not valid. Nothing was changed.",
            items: [["operation": .integer(index), "field": .string(field), "reason": .string(reason)]])
    }
}

extension NativeAgentApply {
    fileprivate static func reason(_ error: DecodingError, kind: String) -> String {
        let problem =
            switch error {
            case .keyNotFound, .valueNotFound: "This field is missing"
            default: "This field does not hold a correct value"
            }
        let form = NativeAgentExample.lists[kind].map { " Call list with the kind \($0) and use its example." }
        return "\(problem) in the canonical form of \(kind).\(form ?? "")"
    }

    fileprivate static func path(_ error: DecodingError) -> String {
        let keys: [any CodingKey]
        switch error {
        case .keyNotFound(let key, let context): keys = context.codingPath + [key]
        case .typeMismatch(_, let context), .valueNotFound(_, let context), .dataCorrupted(let context):
            keys = context.codingPath
        @unknown default: keys = []
        }
        let names = keys.map(\.stringValue).filter { $0 != "_0" }.dropFirst()
        return names.isEmpty ? "value" : names.joined(separator: ".")
    }
}
