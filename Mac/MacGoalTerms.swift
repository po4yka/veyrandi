import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacGoalTerms {
    enum Policy { case manual, deadline, monthly }

    var policy = Policy.manual
    var linked: EntityID<AccountUnit>?
    var reserve = ""
    var monthly = ""

    mutating func load(_ source: NativeGoalSource, locale: Locale) {
        linked = source.goal.account?.id
        if let amount = source.target.definition.minimumReserve {
            reserve = LocalizedMoneyInput.text(amount, locale: locale)
        }
        switch source.target.definition.policy {
        case .amountByDate: policy = .deadline
        case .recurringContribution(let amount, 1):
            policy = .monthly
            monthly = LocalizedMoneyInput.text(amount, locale: locale)
        default: break
        }
    }

    func issue(currency: Currency, locale: Locale) -> Text? {
        if policy == .monthly,
            let found = MacFormIssue.amount(
                monthly, in: Text("Monthly contribution"), currency: currency, locale: locale)
        {
            return found
        }
        guard !reserve.isEmpty else { return nil }
        return MacFormIssue.amount(
            reserve, in: Text("Minimum reserve"), currency: currency, locale: locale, allowsZero: true)
    }

    func apply(to input: inout NativeGoalInput, currency: Currency, end: FinancialDate, locale: Locale) throws {
        input.account = linked
        input.deadline = policy == .deadline ? end : nil
        input.minimumReserve =
            reserve.isEmpty ? nil : try LocalizedMoneyInput.parse(reserve, currency: currency, locale: locale)
        input.monthlyContribution =
            policy == .monthly ? try LocalizedMoneyInput.parse(monthly, currency: currency, locale: locale) : nil
    }

    static func sources(in book: LedgerBook, currency: Currency?) -> [AccountUnit] {
        let accounts = Set(book.accounts.filter { $0.metadata.state.isActive && $0.inclusion.liquidFunding }.map(\.id))
        return book.units.filter {
            $0.metadata.state.isActive && $0.currency == currency && accounts.contains($0.account.id)
        }
    }
}

struct MacGoalFields: View {
    let book: LedgerBook
    let currency: Currency?
    @Binding var terms: MacGoalTerms
    @Binding var end: Date

    var body: some View {
        let names = MacJournalNames(book)
        Picker("Contribution plan", selection: $terms.policy) {
            Text("Manual").tag(MacGoalTerms.Policy.manual)
            Text("Deadline").tag(MacGoalTerms.Policy.deadline)
            Text("Monthly").tag(MacGoalTerms.Policy.monthly)
        }
        switch terms.policy {
        case .manual: EmptyView()
        case .deadline: DatePicker("Date", selection: $end, displayedComponents: .date)
        case .monthly: TextField("Monthly contribution", text: $terms.monthly)
        }
        Picker("Linked account", selection: $terms.linked) {
            Text("None").tag(EntityID<AccountUnit>?.none)
            ForEach(MacGoalTerms.sources(in: book, currency: currency), id: \.id) { item in
                Text(verbatim: names.accounts[item.id] ?? item.currency.code).tag(Optional(item.id))
            }
        }
        TextField("Minimum reserve", text: $terms.reserve)
    }
}
