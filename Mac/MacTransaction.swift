import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacTransaction: Identifiable {
    let event: LedgerEvent
    var id: EntityID<LedgerEvent> { event.id }
    var date: FinancialDate { event.dates.financialDate }
    let title: String
    let category: String
    let account: String
    let mark: NativeEntityIdentity
    let amounts: [Money]
    let kind: String
    var order: AmountOrder { AmountOrder(money: amounts.first) }

    struct AmountOrder: Comparable {
        let money: Money?
        static func < (lhs: Self, rhs: Self) -> Bool {
            guard let left = lhs.money, let right = rhs.money else { return lhs.money == nil && rhs.money != nil }
            if left.currency == right.currency { return left.amount < right.amount }
            return left.currency.code < right.currency.code
        }
    }

    init(_ event: LedgerEvent, book: LedgerBook, names: MacJournalNames) {
        self.event = event
        let component = event.components.first { $0.purpose != .fee } ?? event.components.first
        kind = Self.name(component?.purpose)
        let payee = book.catalog.counterparties.first { $0.id == component?.counterparty?.id }?.name
        title = payee ?? event.content.note ?? kind
        let categories = event.content.classifications.compactMap { $0.category.flatMap { names.categories[$0.id] } }
        category = Set(categories).sorted().joined(separator: ", ")
        let accounts = event.movements.compactMap { names.accounts[$0.accountUnit.id] }
        account = Set(accounts).sorted().joined(separator: ", ")
        mark = .record(event, in: book)
        amounts =
            JournalAmounts.expenses(in: event.components)
            + event.components.filter { $0.purpose != .expense }.flatMap { item -> [Money] in
                let movements = event.movements.filter { $0.component.id == item.id }
                if item.purpose == .transferPrincipal { return movements.map(\.amount) }
                return [movements.first?.amount.isNegative == true ? item.amount.negated() : item.amount]
            }
    }

    static func name(_ purpose: ComponentPurpose?) -> String {
        switch purpose {
        case .income: String(localized: "Income")
        case .expense: String(localized: "Expense")
        case .transferPrincipal: String(localized: "Transfer")
        case .refund: String(localized: "Refund")
        case .fee: String(localized: "Fee")
        case .interest: String(localized: "Interest")
        case .reconciliation: String(localized: "Reconciliation")
        default: capitalName(purpose)
        }
    }

    private static func capitalName(_ purpose: ComponentPurpose?) -> String {
        switch purpose {
        case .debtPrincipal: String(localized: "Debt")
        case .assetPrincipal: String(localized: "Asset")
        case .depositExposure, .depositReturn, .retainedDeposit: String(localized: "Refundable deposit")
        default: String(localized: "Record")
        }
    }
}

struct MacTransactionAmounts: View {
    let row: MacTransaction
    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            ForEach(Array(row.amounts.enumerated()), id: \.offset) { _, money in
                LumenMoneyText(money: money, size: .row, signed: true)
            }
        }
    }
}
