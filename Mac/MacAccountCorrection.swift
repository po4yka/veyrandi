import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacAccountCorrection: View {
    let review: MacCapitalReview
    let account: Account
    let opening: AccountOpening
    @Environment(\.locale) private var locale
    @State private var name = ""
    @State private var amount = ""
    @State private var date = Date()
    @State private var expires = false
    @State private var expiry = Date()
    @State private var funding = false
    @State private var loaded = false

    private var balance: Money? {
        LocalizedMoneyInput.money(amount, currency: opening.amount.currency, locale: locale)
    }

    var body: some View {
        MacCapitalForm(review: review, complete: loaded, prepare: prepare) { fields }
    }

    @ViewBuilder private var fields: some View {
        Section("Edit account") {
            TextField("Account name", text: $name)
            LabeledContent("Currency", value: opening.amount.currency.code)
            TextField("Opening balance", text: $amount).accessibilityIdentifier("correctOpening")
            DatePicker("Balance date", selection: $date, displayedComponents: .date)
            Toggle("Expires", isOn: $expires)
            if expires { DatePicker("Expiry date", selection: $expiry, displayedComponents: .date) }
            if account.type != .credit && account.type != .investment {
                Toggle("Set aside for plans from this account", isOn: $funding)
            }
        }
        .disabled(review.ready)
        .onAppear {
            guard !loaded else { return }
            name = account.name
            amount = LocalizedMoneyInput.text(opening.amount, locale: locale)
            date = opening.date.macDate ?? date
            expires = account.expiry != nil
            expiry = account.expiry?.macDate ?? expiry
            funding = account.inclusion.liquidFunding
            loaded = true
        }
        if review.ready {
            Section("Before changes") {
                Text(verbatim: account.name)
                MacFinancialDateText(day: opening.date)
                LumenMoneyText(money: opening.amount, size: .row)
            }
        }
    }

    private func prepare() {
        let currency = opening.amount.currency
        let unreadable =
            balance == nil
            ? MacFormIssue.amount(amount, in: Text("Opening balance"), currency: currency, locale: locale) : nil
        let end = expires ? MacFinancialDateText.localDay(expiry) : nil
        guard let balance, let day = MacFinancialDateText.localDay(date), !expires || end != nil else {
            review.invalid = true
            review.issue = MacFormIssue.name(name) ?? unreadable
            return
        }
        review.prepare(checking: MacFormIssue.name(name)) { device, instant in
            try NativeAccountCorrection().prepare(
                source: .init(account: account, opening: opening, read: review.edit.source),
                terms: .init(
                    name: name, type: account.type, opening: balance, date: day,
                    expiry: end, liquidFunding: funding),
                deviceID: device, at: instant)
        }
    }
}

struct MacAccountHistory: View {
    let records: [Reconciliation]

    var body: some View {
        if !records.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("History").font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("reconciliationHistory")
                ForEach(records.reversed(), id: \.id) { record in
                    DisclosureGroup {
                        LabeledContent("Statement balance") {
                            LumenMoneyText(money: record.statement, size: .row)
                        }
                        LabeledContent("Book balance") {
                            LumenMoneyText(money: record.ledger, size: .row)
                        }
                        LabeledContent("Difference") {
                            LumenMoneyText(money: record.differenceIfAvailable, size: .row)
                                .accessibilityIdentifier("reconciliationDifference")
                        }
                    } label: {
                        MacFinancialDateText(day: record.cutoff)
                    }
                }
            }
        }
    }
}
