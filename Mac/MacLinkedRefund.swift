import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacLinkedRefund: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let purchase: LedgerEvent
    let remaining: Money
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @State private var amount = ""
    @State private var credited = ""
    @State private var date = Date()
    @State private var purchases = [NativeRefundPurchaseInput]()
    @State private var chosen: [EntityID<ClassificationSplit>: EntityID<VeyrandiCore.Category>?] = [:]
    @State private var excess = false
    @State private var failed = false
    @State private var busy = false
    @State private var loaded = false
    private var book: LedgerBook { read.ledger }
    private var creditCurrency: Currency? { NativePurchaseRefund.creditCurrency(of: purchase, in: book) }
    private var money: Money? { LocalizedMoneyInput.money(amount, currency: remaining.currency, locale: locale) }
    private var credit: Money? {
        creditCurrency.flatMap { LocalizedMoneyInput.money(credited, currency: $0, locale: locale) }
    }

    private var shares: [NativePurchaseRefund.CategoryShare] {
        guard purchases.isEmpty, NativeRecordSplit.isSplit(purchase), let money, money.isPositive else { return [] }
        return NativePurchaseRefund.sharesIfAvailable(of: purchase, amount: money, in: book, categories: chosen)
    }

    private var ready: Bool {
        guard let money, money.isPositive, let day = MacFinancialDateText.localDay(date),
            day >= purchase.dates.financialDate, creditCurrency == nil || credit?.isPositive == true,
            ledger.canSave, ledger.read?.basis == read.basis
        else { return false }
        return excess || !purchases.isEmpty || money.amount <= remaining.amount
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Record a refund").fontWeight(.medium)
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save refund") { Task { await save() } }
                    .keyboardShortcut(.defaultAction).disabled(!ready).accessibilityIdentifier("saveRefund")
            }
            Form {
                Section {
                    LabeledContent("Refundable") { MacMoneyText(money: remaining) }
                    TextField("Amount", text: $amount).accessibilityIdentifier("refundAmount")
                    if let creditCurrency {
                        LabeledContent("Credited to the account") {
                            TextField(creditCurrency.code, text: $credited)
                            Text(verbatim: creditCurrency.code)
                        }
                        if let money, let credit,
                            let difference = NativePurchaseRefund.rateDifferenceIfAvailable(
                                of: purchase, amount: money, credited: credit, in: book)
                        {
                            LabeledContent("Exchange rate difference") {
                                LumenMoneyText(money: difference, size: .row, signed: true)
                            }
                        }
                    }
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }
                allocations
                if !shares.isEmpty { categories }
                if failed || read.basis != ledger.read?.basis {
                    Text("Check the amounts assigned to the purchases and the refund date.")
                }
            }.formStyle(.grouped)
        }
        .padding().frame(minWidth: 530, idealWidth: 670, minHeight: 380, idealHeight: 530)
        .disabled(busy)
        .onAppear {
            guard !loaded else { return }
            loaded = true
            if remaining.isPositive { amount = LocalizedMoneyInput.text(remaining, locale: locale) }
            date = max(Date(), MacWorkDraft.date(purchase.dates.financialDate) ?? Date())
        }
    }

    private var categories: some View {
        Section("Categories") {
            ForEach(shares) { share in
                Picker(
                    selection: Binding(
                        get: { share.part.category?.id },
                        set: { chosen.updateValue($0, forKey: share.id) })
                ) {
                    Text("Uncategorized").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(
                        book.catalog.categories.filter { $0.metadata.state.isActive && $0.applicability != .income },
                        id: \.id
                    ) { item in
                        Text(verbatim: item.name).tag(Optional(item.id))
                    }
                } label: {
                    MacMoneyText(money: share.part.amount)
                }
            }
        }
    }

    private var available: [LedgerEvent] {
        let used = Set(purchases.map(\.id)).union([purchase.id])
        return book.events.filter { !used.contains($0.id) && NativePurchaseRefund.canRefund($0) }
            .sorted { $0.dates.financialDate > $1.dates.financialDate }
    }

    private var remainder: Money? {
        purchases.reduce(money) { value, item in
            guard let received = LocalizedMoneyInput.money(item.received, currency: remaining.currency, locale: locale)
            else { return nil }
            return value?.subtractingIfAvailable(received)
        }
    }

    private var allocations: some View {
        Section("Purchases") {
            let names = MacJournalNames(book)
            let source = MacTransaction(purchase, book: book, names: names, locale: locale)
            LabeledContent(source.title) { LumenMoneyText(money: remainder, size: .row) }
            ForEach($purchases) { $row in
                let item = MacTransaction(row.event, book: book, names: names, locale: locale)
                HStack {
                    Text(verbatim: item.title)
                    MacFinancialDateText(day: item.date)
                    MacTransactionAmounts(row: item)
                    Spacer()
                    Button("Remove", systemImage: "minus.circle") {
                        let id = item.id
                        purchases.removeAll { $0.id == id }
                    }.labelStyle(.iconOnly)
                }
                TextField(remaining.currency.code, text: $row.received)
                if let code = row.event.components.first(where: { $0.purpose == .expense })?.amount.currency,
                    code != remaining.currency
                {
                    TextField(code.code, text: $row.covered)
                }
            }
            if !available.isEmpty {
                Menu("Add purchase") {
                    ForEach(available, id: \.id) { event in
                        let item = MacTransaction(event, book: book, names: names, locale: locale)
                        Button {
                            purchases.append(.init(event: event))
                        } label: {
                            Text(verbatim: item.title)
                            MacFinancialDateText(day: item.date)
                            MacTransactionAmounts(row: item)
                        }
                    }
                }
            }
            Toggle("Allow a refund above the remaining amount", isOn: $excess)
        }
    }

    private func save() async {
        guard ready, !busy, let money, let day = MacFinancialDateText.localDay(date) else { return }
        busy = true
        defer { busy = false }
        let accepted = await ledger.apply(in: read) { device, now in
            let values = try NativeRefundPurchaseInput.allocations(
                purchases,
                in: .init(primary: purchase, total: money, allowExcess: excess, read: book, locale: locale, day: day))
            let parts =
                try purchases.isEmpty && !chosen.isEmpty
                ? NativePurchaseRefund.shares(of: purchase, amount: money, in: book, categories: chosen).map(\.part)
                : nil
            return try NativePurchaseRefund.prepare(
                of: purchase, amount: money, credited: credit, parts: parts, on: day, read: read,
                stamp: (device, now), allocations: values)
        }
        if accepted { dismiss() } else { failed = true }
    }
}
