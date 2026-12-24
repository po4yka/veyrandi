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

    init(_ event: LedgerEvent, book: LedgerBook, names: MacJournalNames, locale: Locale) {
        self.event = event
        let component = event.components.first { $0.purpose != .fee } ?? event.components.first
        kind = Self.name(component?.purpose, locale: locale)
        let payee = book.catalog.counterparties.first { $0.id == component?.counterparty?.id }?.name
        title = payee ?? event.content.note ?? kind
        let categories = event.content.classifications.compactMap { $0.category.flatMap { names.categories[$0.id] } }
        category = Set(categories).sorted().formatted(.list(type: .and, width: .narrow).locale(locale))
        let accounts = event.movements.compactMap { names.accounts[$0.accountUnit.id] }
        account = Set(accounts).sorted().formatted(.list(type: .and, width: .narrow).locale(locale))
        mark = .record(event, in: book)
        amounts =
            JournalAmounts.expenses(in: event.components)
            + event.components.filter { $0.purpose != .expense }.flatMap { item -> [Money] in
                let movements = event.movements.filter { $0.component.id == item.id }
                if item.purpose == .transferPrincipal { return movements.map(\.amount) }
                return [movements.first?.amount.isNegative == true ? item.amount.negated() : item.amount]
            }
    }

    static func name(_ purpose: ComponentPurpose?, locale: Locale) -> String {
        switch purpose {
        case .income: String(localized: LocalizedStringResource("Income", locale: locale))
        case .expense: String(localized: LocalizedStringResource("Expense", locale: locale))
        case .transferPrincipal: String(localized: LocalizedStringResource("Transfer", locale: locale))
        case .refund: String(localized: LocalizedStringResource("Refund", locale: locale))
        case .fee: String(localized: LocalizedStringResource("Fee", locale: locale))
        case .interest: String(localized: LocalizedStringResource("Interest", locale: locale))
        case .reconciliation: String(localized: LocalizedStringResource("Reconciliation", locale: locale))
        default: capitalName(purpose, locale: locale)
        }
    }

    private static func capitalName(_ purpose: ComponentPurpose?, locale: Locale) -> String {
        switch purpose {
        case .debtPrincipal: String(localized: LocalizedStringResource("Debt", locale: locale))
        case .assetPrincipal: String(localized: LocalizedStringResource("Asset", locale: locale))
        case .depositExposure, .depositReturn, .retainedDeposit:
            String(localized: LocalizedStringResource("Refundable deposit", locale: locale))
        default: String(localized: LocalizedStringResource("Record", locale: locale))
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

struct MacTableCommands: ViewModifier {
    let read: FinancialEngineRead
    @Binding var selection: Set<EntityID<LedgerEvent>>
    let editable: Bool
    let edit: (LedgerEvent) -> Void

    func body(content: Content) -> some View {
        content
            .contextMenu(forSelectionType: EntityID<LedgerEvent>.self) { ids in
                if ids.count == 1, let id = ids.first, let event = read.ledger.event(id: id) {
                    Button("Edit") {
                        selection = ids; edit(event)
                    }.disabled(!editable || !event.isEditableInEntryForm)
                }
            } primaryAction: { ids in
                if editable, ids.count == 1, let id = ids.first, let event = read.ledger.event(id: id),
                    event.isEditableInEntryForm
                {
                    edit(event)
                }
            }
    }
}

extension MacTransaction {
    static func formLimit(of event: LedgerEvent) -> LocalizedStringKey {
        let capital: Set<ComponentPurpose> = [
            .debtPrincipal, .interest, .assetPrincipal, .depositExposure, .depositReturn, .retainedDeposit,
        ]
        if event.components.contains(where: { capital.contains($0.purpose) }) {
            return "Change this record in Capital, in the detail of its debt, investment or deposit."
        }
        return "This form cannot change a record with more than one part."
    }
}
