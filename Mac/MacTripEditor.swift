import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacTripEditor: View {
    let ledger: MacLedger
    let edit: MacTripEdit
    let request: MacReport.Request
    let saved: (UUID) -> Void
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var kind = ContextKind.trip
    @State private var budget = ""
    @State private var currency: Currency?
    @State private var travel: Currency?
    @State private var start = Date()
    @State private var end = Date()
    @State private var member = ""
    @State private var sharing = NativeTripSharing.none
    @State private var category: EntityID<VeyrandiCore.Category>?
    @State private var amount = ""
    @State private var plan: [NativeTripCategoryBudget] = []
    @State private var links: Set<UUID> = []
    @State private var search = ""
    @State private var tab = 0
    @State private var issue: Text?
    @State private var saving = false
    @State private var loaded = false
    private var book: LedgerBook { edit.read.ledger }

    var body: some View {
        VStack {
            Picker("Trips", selection: $tab) {
                Text("Details").tag(0)
                Text("Records").tag(1)
                Text("Category plan").tag(2)
                Text("People").tag(3)
            }.pickerStyle(.segmented).labelsHidden().padding([.horizontal, .top])
            switch tab {
            case 1: transactions
            case 2: categories
            case 3: people
            default: details
            }
            if let issue { issue }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") { Task { await save() } }.keyboardShortcut(.defaultAction)
                    .disabled(!ledger.canSave || name.isEmpty || budget.isEmpty || currency == nil)
                    .accessibilityIdentifier("tripSave")
            }.padding()
        }.frame(minWidth: 560, idealWidth: 680, minHeight: 450, idealHeight: 550)
            .disabled(saving).interactiveDismissDisabled(saving)
            .onAppear {
                guard !loaded else { return }
                loaded = true
                let definition = edit.trip?.definition
                name = definition?.name ?? ""
                kind = definition?.kind ?? .trip
                currency = definition?.budget.currency ?? request.currency
                budget = MacLifeInput(locale: locale).text(definition?.budget.amount)
                start = MacWorkDraft.date(definition?.dates.start ?? request.today) ?? start
                end = MacWorkDraft.date(definition?.dates.end ?? request.today) ?? end
                links = edit.trip?.linkedEventIDs ?? []
                sharing = edit.trip?.extras.sharing ?? .none
                plan = edit.trip?.extras.categoryPlan ?? []
                travel = edit.trip?.extras.travelCurrency
            }
    }

    private var details: some View {
        Form {
            TextField("Name", text: $name).accessibilityIdentifier("tripName")
            Picker("Type", selection: $kind) {
                Text("Trip").tag(ContextKind.trip)
                Text("Relocation").tag(ContextKind.relocation)
                Text("Renovation").tag(ContextKind.renovation)
                Text("Event").tag(ContextKind.event)
                Text("Other").tag(ContextKind.other)
            }
            DatePicker("Starts", selection: $start, displayedComponents: .date)
            DatePicker("Ends", selection: $end, displayedComponents: .date)
            TextField("Budget", text: $budget).accessibilityIdentifier("tripBudget")
            MacCapitalCurrency(currency: $currency).disabled(!plan.isEmpty)
            Picker("Travel currency", selection: $travel) {
                Text("None").tag(Currency?.none)
                ForEach(Currency.supportedCodes, id: \.self) { code in
                    Text(verbatim: code).tag(Currency(isoCode: code))
                }
            }
        }.formStyle(.grouped)
    }

    private var transactions: some View {
        let names = MacJournalNames(book)
        let assigned = Set(edit.value.trips.filter { $0.id != edit.trip?.id }.flatMap(\.linkedEventIDs))
        let choices = book.events.filter {
            $0.metadata.state.hasFinancialEffect
                && (!assigned.contains($0.id.rawValue) || links.contains($0.id.rawValue))
                && (search.isEmpty || NativeSourceRecords.title(of: $0, in: book).localizedStandardContains(search))
        }.sorted { $0.dates.financialDate > $1.dates.financialDate }
        return VStack {
            TextField("Search", text: $search)
            List(choices, id: \.id) { event in
                let key = event.id.rawValue
                HStack {
                    Toggle(
                        isOn: Binding(
                            get: { links.contains(key) },
                            set: { enabled in
                                if enabled { links.insert(key) } else { links.remove(key) }
                            })
                    ) { Text(verbatim: NativeSourceRecords.title(of: event, in: book)) }
                    MacFinancialDateText(day: event.dates.financialDate)
                    Spacer()
                    MacTransactionAmounts(row: MacTransaction(event, book: book, names: names, locale: locale))
                    if sharing.isShared && links.contains(key) {
                        Picker("Paid by", selection: payer(key)) {
                            ForEach(sharing.members.indices, id: \.self) { index in
                                Text(verbatim: sharing.members[index]).tag(index)
                            }
                        }.frame(maxWidth: 180)
                    }
                }
            }
        }.padding(.horizontal)
    }

    private var people: some View {
        Form {
            ForEach(sharing.members.indices, id: \.self) { index in
                HStack {
                    Text(verbatim: sharing.members[index])
                    Spacer()
                    Button("Remove") {
                        if let next = sharing.removingMembersIfAvailable(at: IndexSet(integer: index)) {
                            sharing = next
                        } else {
                            issue = Text("This person has records. Remove the payer from them first.")
                        }
                    }
                }
            }
            TextField("Name", text: $member)
            Button("Add person") {
                guard
                    let next = NativeTripSharing.ifValid(
                        members: sharing.members + [member],
                        payers: sharing.payers, settlements: sharing.settlements)
                else { issue = Text("Enter a different name in Name."); return }
                member = ""
                sharing = next
            }.disabled(member.isEmpty)
        }.formStyle(.grouped)
    }

    private var categories: some View {
        Form {
            ForEach(plan, id: \.category) { item in
                HStack {
                    if let name = book.catalog.categories.first(where: { $0.id == item.category })?.name {
                        Text(verbatim: name)
                    }
                    Spacer()
                    LumenMoneyText(money: item.planned, size: .row)
                    Button("Remove") { plan.removeAll { $0.category == item.category } }
                }
            }
            Picker("Category", selection: $category) {
                Text("Choose").tag(EntityID<VeyrandiCore.Category>?.none)
                ForEach(
                    book.catalog.categories.filter { $0.metadata.state.isActive && $0.applicability != .income },
                    id: \.id
                ) { value in
                    Text(verbatim: value.name).tag(Optional(value.id))
                }
            }
            TextField("Amount", text: $amount)
            Button("Save category budget") {
                guard let category, let currency,
                    let money = LocalizedMoneyInput.money(amount, currency: currency, locale: locale),
                    let item = NativeTripCategoryBudget.ifValid(category: category, planned: money)
                else {
                    issue =
                        currency.map {
                            MacFormIssue.amount(amount, in: Text("Amount"), currency: $0, locale: locale)
                        } ?? Text("Choose a currency in Currency.")
                    return
                }
                plan.removeAll { $0.category == category }
                plan.append(item)
                amount = ""
                self.category = nil
            }.disabled(category == nil || amount.isEmpty)
        }.formStyle(.grouped)
    }
}

extension MacTripEditor {
    private func payer(_ key: UUID) -> Binding<Int> {
        Binding(
            get: { sharing.payers[key] ?? 0 },
            set: { index in
                var payers = sharing.payers
                payers[key] = index
                if let next = NativeTripSharing.ifValid(
                    members: sharing.members, payers: payers, settlements: sharing.settlements)
                {
                    sharing = next
                }
            })
    }

    fileprivate func save() async {
        guard let currency else { issue = Text("Choose a currency in Currency."); return }
        guard let first = MacFinancialDateText.localDay(start), let last = MacFinancialDateText.localDay(end) else {
            issue = Text("Choose a start date and an end date."); return
        }
        if let found = MacFormIssue.name(name) ?? MacFormIssue.dates(start: first, end: last)
            ?? MacFormIssue.amount(budget, in: Text("Budget"), currency: currency, locale: locale, allowsZero: true)
        {
            issue = found; return
        }
        saving = true
        defer { saving = false }
        do {
            let definition = try NativeOverviewTripDefinition(
                name: name.trimmingCharacters(in: .whitespacesAndNewlines), kind: kind,
                dates: .init(start: first, end: last),
                budget: LocalizedMoneyInput.parse(budget, currency: currency, locale: locale))
            let next = try NativeTripSharing(
                members: sharing.members, payers: sharing.payers.filter { links.contains($0.key) },
                settlements: sharing.settlements)
            let value = try NativeOverviewTrip(
                id: edit.trip?.id ?? UUID(), definition: definition,
                linkedEventIDs: links, extras: .init(travelCurrency: travel, sharing: next, categoryPlan: plan))
            guard await ledger.saveTrip(value, replacing: edit) else {
                issue = Text("The change could not be saved."); return
            }
            saved(value.id)
            dismiss()
        } catch { issue = MacFormIssue.failure(error) }
    }
}
