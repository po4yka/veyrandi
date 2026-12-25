import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacSpendingEditor: View {
    let ledger: MacLedger
    let edit: MacSpendingPlans.Edit
    let currency: Currency
    let saved: (UUID) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden
    @State private var name = ""
    @State private var kind = PlanKind.purchase
    @State private var priority = NativePlanPriority.normal
    @State private var amount = ""
    @State private var code: Currency?
    @State private var fees = ""
    @State private var included = false
    @State private var quantity = 1
    @State private var dated = false
    @State private var date = Date()
    @State private var note = ""
    @State private var failed = false
    @State private var saving = false

    private var purchase: Bool {
        if let plan = edit.original { return plan.kind == .purchase && NativePlanPurchase(reading: plan) != nil }
        return kind == .purchase
    }

    private var current: Bool {
        guard let life = ledger.life else { return false }
        return !hidden && life.scope == edit.life.scope && life.book.revision == edit.life.book.revision
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                if current {
                    Section {
                        TextField("Name", text: $name).accessibilityIdentifier("spendingName")
                        if kind != .purchase {
                            Picker("Type", selection: $kind) {
                                Text("Relocation").tag(PlanKind.relocation)
                                Text("Repair").tag(PlanKind.repair)
                                Text("Other").tag(PlanKind.other)
                            }
                        }
                        Picker("Priority", selection: $priority) {
                            Text("Low").tag(NativePlanPriority.low)
                            Text("Normal").tag(NativePlanPriority.normal)
                            Text("High").tag(NativePlanPriority.high)
                        }
                        Toggle("Target date", isOn: $dated)
                        if dated { DatePicker("Date", selection: $date, displayedComponents: .date) }
                    }
                    amountFields
                    TextField("Note", text: $note, axis: .vertical).lineLimit(1...4)
                    if failed { Text("Check the name, amount and currency.") }
                } else {
                    Text("The book changed. Close this window and try again.")
                }
            }.formStyle(.grouped)
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") { Task { await save() } }
                    .keyboardShortcut(.defaultAction)
                    .disabled(
                        !current || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !ledger.canSave)
            }.padding()
        }
        .frame(width: 470, height: 490).disabled(saving).interactiveDismissDisabled(saving)
        .onAppear { load() }
    }

    @ViewBuilder private var amountFields: some View {
        if purchase || edit.original?.costs.isEmpty != false {
            Section {
                TextField(purchase ? "Unit price" : "Estimated cost", text: $amount)
                    .accessibilityIdentifier("spendingAmount")
                MacCapitalCurrency(currency: $code)
                if purchase {
                    Stepper(value: $quantity, in: 1...99) {
                        LabeledContent("Quantity", value: quantity.formatted(.number.locale(locale)))
                    }
                    TextField("Delivery or fees", text: $fees)
                    if !fees.isEmpty { Toggle("Included in price", isOn: $included) }
                }
            }
        }
    }

    private func load() {
        kind = edit.kind
        code = currency
        guard let plan = edit.original else { return }
        name = plan.name
        priority = plan.priority
        note = plan.note ?? ""
        if let day = plan.targetDate, let instant = MacWorkDraft.date(day) { date = instant; dated = true }
        code = plan.currency ?? currency
        if purchase, let value = NativePlanPurchase(reading: plan) {
            amount = input(value.price)
            fees = input(value.fees)
            included = value.feesIncluded
            quantity = value.quantity
        } else {
            amount = input(plan.estimate)
        }
    }

    private func input(_ value: Money?) -> String {
        value?.amount.canonicalString.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".") ?? ""
    }

    private func money(_ text: String) throws -> Money? {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        guard let code else { throw DomainValidationError.invalidValue("plan currency") }
        return try LocalizedMoneyInput.parse(text, currency: code, locale: locale)
    }

    private func plan() throws -> NativePlan {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let now = Date()
        var value =
            edit.original
            ?? NativePlan(
                name: title, kind: kind, status: .active, wishlist: purchase ? .wanted : nil,
                createdAt: now, updatedAt: now)
        value.name = title
        value.kind = kind
        value.targetDate = dated ? MacFinancialDateText.localDay(date) : nil
        value.priority = priority
        let details = note.trimmingCharacters(in: .whitespacesAndNewlines)
        value.note = details.isEmpty ? nil : details
        if purchase {
            let entry = try NativePlanPurchase(
                quantity: quantity, price: money(amount), fees: money(fees), feesIncluded: included && !fees.isEmpty)
            value.costs = try entry.costs(
                name: title,
                feeName: String(localized: LocalizedStringResource("Delivery or fees", locale: locale)),
                keeping: value.costs)
            value.estimate = nil
        } else if value.costs.isEmpty {
            value.estimate = try money(amount)
        }
        value.updatedAt = max(now, value.createdAt)
        return value
    }

    private func save() async {
        guard current, !saving else { return }
        saving = true
        defer { saving = false }
        do {
            let value = try plan()
            var book = edit.life.book
            if let index = book.plans.firstIndex(where: { $0.id == value.id }) {
                book.plans[index] = value
            } else {
                book.plans.append(value)
            }
            try book.validate()
            guard await ledger.saveLife(book, scope: edit.life.scope) else { failed = true; return }
            saved(value.id)
            dismiss()
        } catch { failed = true }
    }
}
