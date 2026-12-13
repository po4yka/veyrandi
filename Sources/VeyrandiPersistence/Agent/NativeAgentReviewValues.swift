import Foundation
import VeyrandiCore

struct NativeAgentSection: Sendable {
    typealias Kind = LedgerWireEntityReference.Kind

    struct Entry {
        let id: UUID
        let value: NativeAgentJSON
        let position: Int
        let record: NativeAgentReviewRecord?
    }

    let name: String
    let kind: Kind?
    private let select: @Sendable (LedgerBook, Set<UUID>?) throws -> [Entry]

    static let all: [Self] = [
        section("accounts", .account, \.accounts, \.id.rawValue, LedgerWireAccount.init),
        section("units", .unit, \.units, \.id.rawValue, LedgerWireUnit.init),
        section("openings", .opening, \.openings, \.id.rawValue, LedgerWireOpening.init),
        section("reconciliations", .reconciliation, \.reconciliations, \.id.rawValue, LedgerWireReconciliation.init),
        section("categories", .category, \.catalog.categories, \.id.rawValue, LedgerWireCategory.init),
        section("tags", .tag, \.catalog.tags, \.id.rawValue, LedgerWireTag.init),
        section("places", .place, \.catalog.places, \.id.rawValue, LedgerWirePlace.init),
        section("rules", .rule, \.catalog.rules, \.id.rawValue, LedgerWireRule.init),
        section("templates", .template, \.catalog.templates, \.id.rawValue, LedgerWireTemplate.init),
        section("counterparties", .counterparty, \.catalog.counterparties, \.id.rawValue, LedgerWireCounterparty.init),
        section("debts", .debt, \.capital.debts, \.debt.id.rawValue, LedgerWireDebtPlan.init),
        section("assets", .asset, \.capital.assets, \.asset.id.rawValue, LedgerWireInvestmentAsset.init),
        section(
            "holdings", .assetPosition, \.capital.holdings, \.position.id.rawValue, LedgerWireInvestmentHolding.init),
        section("noncash", .noncashPosition, \.capital.noncash, \.id.rawValue, LedgerWireNoncashPosition.init),
        section(
            "capitalSnapshots", .capitalSnapshot, \.capital.snapshots, \.id.rawValue, LedgerWireCapitalSnapshot.init),
        section(
            "subscriptions", .subscription, \.planning.subscriptions, \.subscription.id.rawValue,
            LedgerWireSubscription.init),
        section(
            "repeatingPayments", .repeatingPayment, \.planning.repeatingPayments, \.payment.id.rawValue,
            LedgerWireRepeatingPayment.init),
        section("budgets", .budget, \.planning.budgets, \.budget.id.rawValue, LedgerWireBudget.init),
        section("targets", .fundingTarget, \.planning.targets, \.id.rawValue, LedgerWireFundingTarget.init),
        section("goals", .goal, \.planning.goals, \.id.rawValue, LedgerWireGoal.init),
        section("trash", nil, \.trash, \.group.id.rawValue, LedgerWireTrash.init),
        Self(name: "events", kind: .event, select: events),
    ]

    static func section(for kind: Kind) -> Self? { all.first { $0.kind == kind } }

    func entries(in book: LedgerBook, ids: Set<UUID>? = nil) throws(NativeAgentToolError) -> [Entry] {
        do {
            return try select(book, ids)
        } catch {
            throw NativeAgentToolError(.unavailable, "The selected entities could not be encoded.")
        }
    }

    private static func section<T, Wire: Encodable>(
        _ name: String, _ kind: Kind?, _ items: @escaping @Sendable (LedgerBook) -> [T],
        _ id: @escaping @Sendable (T) -> UUID, _ wire: @escaping @Sendable (T) -> Wire
    ) -> Self {
        Self(name: name, kind: kind) { book, ids in
            let encoder = JSONEncoder()
            let decoder = JSONDecoder()
            return try items(book).enumerated().compactMap { index, item in
                let key = id(item)
                guard ids?.contains(key) != false else { return nil }
                let value = try decoder.decode(NativeAgentJSON.self, from: encoder.encode(wire(item)))
                return Entry(id: key, value: value, position: index + 1, record: nil)
            }
        }
    }

    private static func events(in book: LedgerBook, ids: Set<UUID>?) throws -> [Entry] {
        guard let ids else { return [] }
        let events: [LedgerEvent]
        if ids.count == 1, let id = ids.first {
            events = book.event(id: .init(id)).map { [$0] } ?? []
        } else {
            events = book.eventRows.filter { ids.contains($0.id.rawValue) }
        }
        let rows = NativeAgentRecordRows(book)
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        return try events.map { event in
            let value = try decoder.decode(NativeAgentJSON.self, from: encoder.encode(LedgerWireEvent(event)))
            return Entry(id: event.id.rawValue, value: value, position: 0, record: rows.review(event))
        }
    }
}

struct NativeAgentReviewValues {
    typealias Kind = LedgerWireEntityReference.Kind
    private var entries: [Kind: [UUID: NativeAgentSection.Entry]] = [:]

    subscript(_ reference: LedgerWireEntityReference) -> NativeAgentSection.Entry? {
        entries[reference.kind]?[reference.reference.id]
    }

    init(book: LedgerBook, selected: [Kind: Set<UUID>]) throws {
        for (kind, ids) in selected {
            guard let section = NativeAgentSection.section(for: kind) else {
                throw DomainValidationError.missingReference("proposal review section")
            }
            for entry in try section.entries(in: book, ids: ids) {
                entries[kind, default: [:]][entry.id] = entry
            }
        }
    }
}
