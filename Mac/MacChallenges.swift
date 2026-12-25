import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacChallenges: View {
    let context: MacPurchaseContext
    @State private var selection: UUID?

    var body: some View {
        let items = context.session.book.challenges
        HSplitView {
            VStack(alignment: .leading) {
                List(items, selection: $selection) { challenge in
                    VStack(alignment: .leading) {
                        Text(verbatim: challenge.name)
                        MacPeriodText(period: challenge.period).foregroundStyle(.secondary)
                    }.tag(challenge.id)
                }
                Button("New challenge", systemImage: "plus") { selection = nil }.padding()
            }.frame(minWidth: 260)
            let original = items.first { $0.id == selection }
            MacChallengeEditor(context: context, original: original) { selection = $0 }
                .id(original)
                .frame(minWidth: 380)
        }
    }
}

private struct MacChallengeEditor: View {
    let context: MacPurchaseContext
    let original: NativeSpendingChallenge?
    let select: (UUID?) -> Void
    @Environment(\.locale) private var locale
    @State private var name = ""
    @State private var start = Date()
    @State private var end = Date()
    @State private var amount = ""
    @State private var currency: Currency?
    @State private var categories = Set<EntityID<VeyrandiCore.Category>>()
    @State private var payees = Set<EntityID<Counterparty>>()
    @State private var tags = Set<EntityID<Tag>>()
    @State private var issue: Text?
    @State private var removing = false

    var body: some View {
        Form {
            if let original { MacChallengeProgress(context: context, challenge: original) }
            TextField("Name", text: $name)
            DatePicker("Starts", selection: $start, displayedComponents: .date)
            DatePicker("Ends", selection: $end, in: start..., displayedComponents: .date)
            TextField("Allowance", text: $amount)
            MacCapitalCurrency(currency: $currency)
            scope
            Button("Save challenge") { Task { await save() } }
                .disabled(name.isEmpty || (tags.isEmpty && payees.isEmpty && categories.isEmpty))
            if let original {
                Button("Remove challenge", role: .destructive) { removing = true }
                    .confirmationDialog("Remove challenge?", isPresented: $removing) {
                        Button("Remove", role: .destructive) { Task { await remove(original) } }
                    }
            }
            if let issue { issue }
        }
        .formStyle(.grouped)
        .onAppear { fill() }
        .onChange(of: start) { if end < start { end = start } }
    }

    private var scope: some View {
        Section("Include at least one category, payee or tag") {
            DisclosureGroup("Categories") {
                ForEach(context.expenseCategories, id: \.id) { item in
                    Toggle(item.name, isOn: membership(item.id, $categories))
                }
            }
            DisclosureGroup("Payees") {
                let choices = context.read.ledger.catalog.counterparties.filter { $0.metadata.state.isActive }
                ForEach(choices, id: \.id) { item in
                    Toggle(item.name, isOn: membership(item.id, $payees))
                }
            }
            DisclosureGroup("Tags") {
                ForEach(context.read.ledger.catalog.tags.filter { $0.metadata.state.isActive }, id: \.id) { item in
                    Toggle(item.name, isOn: membership(item.id, $tags))
                }
            }
        }
    }

    private func membership<T: Hashable>(_ id: T, _ set: Binding<Set<T>>) -> Binding<Bool> {
        Binding(
            get: { set.wrappedValue.contains(id) },
            set: { enabled in
                if enabled { set.wrappedValue.insert(id) } else { set.wrappedValue.remove(id) }
            })
    }

    private func fill() {
        currency = original?.allowance.currency ?? context.request.currency
        guard let original else {
            end = Calendar.current.date(byAdding: .day, value: 29, to: start) ?? start
            return
        }
        name = original.name
        amount = LocalizedMoneyInput.text(original.allowance, locale: locale)
        start = MacWorkDraft.date(original.period.start) ?? start
        end = MacWorkDraft.date(original.period.end) ?? end
        categories = original.categories
        payees = original.payees
        tags = original.tags
    }

    private func remove(_ value: NativeSpendingChallenge) async {
        guard context.valid else { issue = Text("The book changed. Reopen the editor."); return }
        if await context.session.update({ $0.challenges.removeAll { $0.id == value.id } }) {
            issue = nil
            select(nil)
        } else {
            issue = Text("The change could not be saved.")
        }
    }

    private var fieldIssue: Text? {
        if let found = MacFormIssue.name(name) { return found }
        guard let currency else { return Text("Choose a currency in Currency.") }
        if let found = MacFormIssue.amount(amount, in: Text("Allowance"), currency: currency, locale: locale) {
            return found
        }
        if end < start { return Text("The end date is before the start date.") }
        if tags.isEmpty && payees.isEmpty && categories.isEmpty {
            return Text("Choose at least one category, payee or tag.")
        }
        return nil
    }

    private func save() async {
        guard context.valid else { issue = Text("The book changed. Reopen the editor."); return }
        if let fieldIssue { issue = fieldIssue; return }
        guard let currency, let money = LocalizedMoneyInput.money(amount, currency: currency, locale: locale),
            let first = MacFinancialDateText.localDay(start), let last = MacFinancialDateText.localDay(end)
        else { issue = Text("Choose a start date and an end date."); return }
        let id = original?.id ?? UUID()
        let saved = await context.session.update { book in
            let value = try NativeSpendingChallenge(
                id: id, name: name, period: .init(start: first, end: last), categories: categories,
                payees: payees, tags: tags, allowance: money)
            if let index = book.challenges.firstIndex(where: { $0.id == id }) {
                book.challenges[index] = value
            } else {
                book.challenges.append(value)
            }
        }
        if saved {
            issue = nil
            select(id)
        } else {
            issue = Text("The change could not be saved.")
        }
    }
}

private struct MacChallengeProgress: View {
    @Environment(\.locale) private var locale
    let context: MacPurchaseContext
    let challenge: NativeSpendingChallenge

    var body: some View {
        let captures = context.session.book.captures
        let today = context.request.today
        let ledger = context.read.ledger
        let status = NativeChallenges.statusIfAvailable(
            challenge, read: context.read, rates: context.request.preferences.activeRates,
            captures: captures, today: today)
        Section("Progress") {
            switch status {
            case .over(let spent, _): LabeledContent("Over · Spent") { MacMoneyText(money: spent) }
            case .onTrack(let left): LabeledContent("Left") { MacMoneyText(money: left) }
            case .unknown(let count, let left):
                LabeledContent("Pending drafts", value: count.formatted(.number.locale(locale)))
                LabeledContent("Left before drafts") { MacMoneyText(money: left) }
            case .unavailable, nil: Text("Report unavailable")
            }
            DisclosureGroup("Days") {
                if let days = NativeChallenges.daysIfAvailable(
                    challenge, ledger: ledger, captures: captures, today: today)
                {
                    LazyVStack {
                        ForEach(days, id: \.day) { item in
                            HStack {
                                MacFinancialDateText(day: item.day)
                                Spacer()
                                switch item.state {
                                case .avoided: Text("No spending")
                                case .consumed: Text("Spent")
                                case .unknown: Text("Pending drafts")
                                case .upcoming: Text("Upcoming")
                                }
                            }
                        }
                    }
                } else {
                    Text("Report unavailable")
                }
            }
        }
    }
}
