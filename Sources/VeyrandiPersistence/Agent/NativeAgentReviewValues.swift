import Foundation
import VeyrandiCore

struct NativeAgentReviewValues {
    struct Entry {
        let value: NativeAgentJSON
        let position: Int
        let record: NativeAgentReviewRecord?
    }

    typealias Kind = LedgerWireEntityReference.Kind
    private var entries: [Kind: [UUID: Entry]] = [:]

    subscript(_ reference: LedgerWireEntityReference) -> Entry? { entries[reference.kind]?[reference.reference.id] }

    init(book: LedgerBook, selected: [Kind: Set<UUID>]) throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        func collect<T, Wire: Encodable>(
            _ kind: Kind, _ items: [T], _ key: KeyPath<T, UUID>, _ wire: (T) -> Wire,
            record: (T) -> NativeAgentReviewRecord? = { _ in nil }
        ) throws {
            guard let identifiers = selected[kind] else { return }
            for (index, item) in items.enumerated() where identifiers.contains(item[keyPath: key]) {
                let value = try decoder.decode(NativeAgentJSON.self, from: encoder.encode(wire(item)))
                entries[kind, default: [:]][item[keyPath: key]] = Entry(
                    value: value, position: index + 1, record: record(item))
            }
        }
        if selected[.event] != nil {
            try collect(
                .event, book.events, \.id.rawValue, LedgerWireEvent.init, record: NativeAgentRecordRows(book).review)
        }
        try collect(.account, book.accounts, \.id.rawValue, LedgerWireAccount.init)
        try collect(.unit, book.units, \.id.rawValue, LedgerWireUnit.init)
        try collect(.opening, book.openings, \.id.rawValue, LedgerWireOpening.init)
        try collect(.reconciliation, book.reconciliations, \.id.rawValue, LedgerWireReconciliation.init)
        try collect(.category, book.catalog.categories, \.id.rawValue, LedgerWireCategory.init)
        try collect(.tag, book.catalog.tags, \.id.rawValue, LedgerWireTag.init)
        try collect(.place, book.catalog.places, \.id.rawValue, LedgerWirePlace.init)
        try collect(.rule, book.catalog.rules, \.id.rawValue, LedgerWireRule.init)
        try collect(.template, book.catalog.templates, \.id.rawValue, LedgerWireTemplate.init)
        try collect(.counterparty, book.catalog.counterparties, \.id.rawValue, LedgerWireCounterparty.init)
        try collect(.budget, book.planning.budgets, \.budget.id.rawValue, LedgerWireBudget.init)
        try collect(
            .repeatingPayment, book.planning.repeatingPayments, \.payment.id.rawValue, LedgerWireRepeatingPayment.init)
        try collect(.fundingTarget, book.planning.targets, \.id.rawValue, LedgerWireFundingTarget.init)
        try collect(.goal, book.planning.goals, \.id.rawValue, LedgerWireGoal.init)
        try collect(.debt, book.capital.debts, \.debt.id.rawValue, LedgerWireDebtPlan.init)
        try collect(.asset, book.capital.assets, \.asset.id.rawValue, LedgerWireInvestmentAsset.init)
        try collect(.assetPosition, book.capital.holdings, \.position.id.rawValue, LedgerWireInvestmentHolding.init)
        try collect(.noncashPosition, book.capital.noncash, \.id.rawValue, LedgerWireNoncashPosition.init)
        try collect(.capitalSnapshot, book.capital.snapshots, \.id.rawValue, LedgerWireCapitalSnapshot.init)
    }
}
