import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCaptureReview: View {
    @Bindable var session: NativeCaptureSession
    @State private var editing: NativeCaptureCard?
    @Environment(\.amountsHidden) private var hidden
    @AppStorage(VeyrandiMacApp.setting("macBookHidden")) private var locked = false

    var body: some View {
        Form {
            if let book = session.book {
                let names = MacJournalNames(book)
                Picker("Account", selection: Binding(get: { session.unitID }, set: session.selectUnit)) {
                    Text("Select an account").tag(Optional<EntityID<AccountUnit>>.none)
                    ForEach(session.units, id: \.id) { unit in
                        Text(verbatim: (names.accounts[unit.id] ?? "") + " · " + unit.currency.code)
                            .tag(Optional(unit.id))
                    }
                }.disabled(session.hasRetainedCommand)
            }
            if session.canKeepImage {
                Toggle("Keep the cropped image with the record", isOn: $session.keepsImage)
                    .disabled(session.hasRetainedCommand)
            }
            if session.cards.isEmpty { Text("No more records to review.") }
            ForEach(session.cards) { card in
                Section {
                    row(card)
                    decisions(card)
                }
            }
            ForEach(Array(session.notUnderstood.enumerated()), id: \.offset) { _, passage in
                Section("Not recognized") {
                    Text(verbatim: passage).textSelection(.enabled)
                    Button("Ignore") { session.ignore(passage) }
                }
            }
        }
        .formStyle(.grouped)
        .sheet(item: $editing) { card in
            if !locked, !hidden, let unit = session.unit {
                MacCaptureEdit(session: session, unit: unit, card: card)
            } else {
                Text("Content hidden").padding()
            }
        }
    }

    private func row(_ card: NativeCaptureCard) -> some View {
        let money = NativeCaptureReview.money(card, unit: session.unit)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Toggle(
                    isOn: Binding(
                        get: { session.isSelected(card.id) },
                        set: { session.select(card.id, $0) })
                ) {
                    Text(verbatim: card.item.name.isEmpty ? card.item.quote : card.item.name)
                }
                .toggleStyle(.checkbox).macSolidTint()
                .disabled(money == nil || session.needsDecision(card) || session.isLocked(card))
                Spacer()
                if let money { LumenMoneyText(money: money, size: .row) }
            }
            HStack {
                if card.planned {
                    Text("Planned payment")
                } else {
                    Text(card.item.kind == .expense ? LocalizedStringKey("Expense") : "Income")
                }
                if let date = card.item.date { MacFinancialDateText(day: date) }
            }
            Text(verbatim: card.item.quote).foregroundStyle(.secondary).textSelection(.enabled)
            if let book = session.book {
                category(card, in: book)
            }
            ForEach(NativeCaptureReview.issues(card, unit: session.unit), id: \.self) { issue in
                Text(Self.note(issue)).font(Font.allo(.footnote))
            }
        }
    }

    private func category(_ card: NativeCaptureCard, in book: LedgerBook) -> some View {
        let categories = NativeCaptureReview.categories(for: card.item.kind, in: book)
        return Picker(
            "Category",
            selection: Binding(
                get: { card.category?.id },
                set: { id in session.setCategory(categories.first { $0.id == id }, for: card) })
        ) {
            Text("None").tag(Optional<EntityID<VeyrandiCore.Category>>.none)
            ForEach(categories, id: \.id) { category in
                Text(verbatim: category.name).tag(Optional(category.id))
            }
        }.disabled(session.isLocked(card))
    }

    @ViewBuilder private func decisions(_ card: NativeCaptureCard) -> some View {
        if let duplicate = session.duplicate(of: card) {
            Label("Possible duplicate", systemImage: "doc.on.doc")
            HStack {
                MacFinancialDateText(day: duplicate.date)
                Text(verbatim: duplicate.name)
                LumenMoneyText(money: duplicate.amount, size: .row)
            }
            Button("Keep both") { session.keepBoth(card) }
        }
        HStack {
            if let day = MacFinancialDateText.localDay(session.ledger.now()) {
                if NativeCaptureReview.canPlan(card) {
                    Button("Plan payment") { session.planCard(card, today: day) }
                }
                if card.item.issues.contains(.invoice) {
                    Button("Paid today") { session.recordInvoice(card, today: day) }
                }
            }
            Spacer()
            Button("Edit") { editing = card }.disabled(session.unit == nil)
            Button("Exclude") { session.remove(card) }
        }.disabled(session.isLocked(card))
    }

    private static func note(_ issue: NativeCaptureIssue) -> LocalizedStringKey {
        switch issue {
        case .missingAmount, .invalidAmount: "Check the amount."
        case .severalAmounts: "Several totals found. Check the amount."
        case .otherCurrency: "Choose an account in the original currency or edit the amount."
        case .repeats: "Check the schedule."
        case .assumedDate, .missingDate: "Check the date. Today is selected."
        case .futureDate: "The date is in the future."
        case .invoice: "Plan this payment or confirm it was paid."
        }
    }
}

private struct MacCaptureEdit: View {
    let session: NativeCaptureSession
    let unit: AccountUnit
    let card: NativeCaptureCard
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var amount = ""
    @State private var kind = NativeCaptureItemKind.expense
    @State private var date = Date()

    private var money: Money? { LocalizedMoneyInput.money(amount, currency: unit.currency, locale: locale) }

    var body: some View {
        VStack {
            Form {
                Text(verbatim: card.item.quote).textSelection(.enabled)
                TextField("Payee", text: $name)
                Picker("Record type", selection: $kind) {
                    Text("Expense").tag(NativeCaptureItemKind.expense)
                    Text("Income").tag(NativeCaptureItemKind.income)
                }.disabled(card.planned || card.item.issues.contains(.invoice))
                HStack {
                    TextField("Amount", text: $amount)
                    Text(verbatim: unit.currency.code)
                }
                DatePicker("Date", selection: $date, displayedComponents: .date)
            }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Apply") {
                    guard let money, money.isPositive, let day = MacFinancialDateText.localDay(date) else { return }
                    session.revise(card, name: name, kind: kind, amount: money, date: day)
                    dismiss()
                }.keyboardShortcut(.defaultAction)
                    .disabled(money?.isPositive != true || name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }.padding(20).frame(width: 420)
            .onAppear {
                name = card.item.name
                kind = card.item.kind
                if let day = card.item.date {
                    date =
                        Calendar(identifier: .gregorian).date(
                            from: .init(year: day.year, month: day.month, day: day.day, hour: 12)) ?? date
                }
                if let money = NativeCaptureReview.money(card, unit: unit) {
                    amount = LocalizedMoneyInput.text(money, locale: locale)
                }
            }
    }
}
