import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacPurchasePatterns: View {
    let context: MacPurchaseContext
    @Environment(\.locale) private var locale
    @State private var threshold = ""
    @State private var currency: Currency?
    @State private var issue: Text?
    @State private var categories = Set<EntityID<VeyrandiCore.Category>>()

    var body: some View {
        let groups = NativePurchasePatterns.groups(ledger: context.read.ledger, book: context.session.book)
        Form {
            Section("Small purchases") {
                TextField("Threshold", text: $threshold)
                MacCapitalCurrency(currency: $currency)
                if let value = context.session.book.settings.smallPurchaseThreshold,
                    let small = NativePurchasePatterns.smallIfAvailable(
                        ledger: context.read.ledger, threshold: value, today: context.request.today)
                {
                    MacPeriodText(period: small.period)
                    LabeledContent("Purchases", value: small.count.formatted(.number.locale(locale)))
                    LabeledContent("Total") { MacMoneyText(money: small.total) }
                    records(small.records)
                }
                DisclosureGroup("Review categories") {
                    ForEach(context.expenseCategories, id: \.id) { value in
                        Toggle(value.name, isOn: included(value.id))
                    }
                }
                Button("Save preferences") { Task { await save() } }
                if let issue { issue }
            }
            Section("Purchase patterns") {
                if groups.isEmpty { Text("No purchase reviews") }
                ForEach(groups.indices, id: \.self) { index in
                    let group = groups[index]
                    HStack {
                        label(group.key)
                        Spacer()
                        LabeledContent("Answers", value: group.answered.formatted(.number.locale(locale))).fixedSize()
                        LabeledContent(
                            "Not worth it", value: group.notWorthIt.formatted(.number.locale(locale))
                        ).fixedSize()
                        if let percent = group.percent {
                            Text(Decimal(percent) / 100, format: .percent)
                        }
                    }
                    records(group.records)
                }
            }
        }
        .formStyle(.grouped)
        .onAppear {
            let settings = context.session.book.settings
            categories = settings.reviewCategories
            currency = settings.smallPurchaseThreshold?.currency ?? context.request.currency
            threshold = settings.smallPurchaseThreshold.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
        }
    }

    private func records(_ ids: [EntityID<LedgerEvent>]) -> some View {
        DisclosureGroup("Transactions") {
            let set = Set(ids)
            let book = context.read.ledger
            let names = MacJournalNames(book)
            ForEach(book.events.filter { set.contains($0.id) }, id: \.id) { event in
                let row = MacTransaction(event, book: book, names: names, locale: locale)
                HStack {
                    MacFinancialDateText(day: row.date)
                    Text(verbatim: row.title)
                    Spacer()
                    MacTransactionAmounts(row: row)
                }
            }
        }
    }

    @ViewBuilder private func label(_ key: NativePatternKey) -> some View {
        switch key {
        case .category(let name?): Text(verbatim: name)
        case .category(nil): Text("No category")
        case .payee(let name?): Text(verbatim: name)
        case .payee(nil): Text("No payee")
        case .weekday(let index): Text(verbatim: locale.calendar.standaloneWeekdaySymbols[(index + 1) % 7])
        case .timeBand(let band): Text(verbatim: ["06:00–12:00", "12:00–18:00", "18:00–22:00", "22:00–06:00"][band])
        case .noTime: Text("No time")
        case .afterIncome(let index): income(index)
        case .noIncome: Text("No prior income")
        }
    }

    @ViewBuilder private func income(_ index: Int) -> some View {
        switch index {
        case 0: Text("0–2 days after income")
        case 1: Text("3–7 days after income")
        default: Text("8 or more days after income")
        }
    }

    private func included(_ id: EntityID<VeyrandiCore.Category>) -> Binding<Bool> {
        Binding(
            get: { categories.contains(id) },
            set: { yes in
                if yes { categories.insert(id) } else { categories.remove(id) }
            })
    }

    private func save() async {
        guard context.valid else { issue = Text("The book changed. Reopen the editor."); return }
        guard let currency else { issue = Text("Choose a currency in Currency."); return }
        if !threshold.isEmpty,
            let problem = MacFormIssue.amount(threshold, in: Text("Threshold"), currency: currency, locale: locale)
        {
            issue = problem
            return
        }
        let amount = LocalizedMoneyInput.money(threshold, currency: currency, locale: locale)
        let saved = await context.session.update {
            $0.settings.smallPurchaseThreshold = amount
            $0.settings.reviewCategories = categories
        }
        issue = saved ? nil : Text("The change could not be saved.")
    }
}
