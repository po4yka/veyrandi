import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacSpendingTerms: View {
    let ledger: MacLedger
    let plan: NativePlan
    let life: MacLife
    let currency: Currency
    @Environment(\.amountsHidden) private var hidden
    @State private var edit: Term?

    enum Term: Identifiable {
        case cost(NativePlanCost?)
        case stage(NativePlanStage?)

        var id: String {
            switch self {
            case .cost: "cost"
            case .stage: "stage"
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(plan.costs) { line in
                Button {
                    edit = .cost(line)
                } label: {
                    HStack {
                        Text(verbatim: line.name)
                        Spacer()
                        LumenMoneyText(money: line.price, size: .row)
                    }
                }.buttonStyle(.plain)
            }
            ForEach(plan.stages) { stage in
                Button {
                    edit = .stage(stage)
                } label: {
                    VStack(alignment: .leading) {
                        HStack {
                            Text(verbatim: stage.name)
                            Spacer()
                            LumenMoneyText(money: stage.amount, size: .row)
                        }
                        if let day = stage.dueDate { MacFinancialDateText(day: day).foregroundStyle(.secondary) }
                    }
                }.buttonStyle(.plain)
            }
            Menu("Add") {
                Button("Cost item") { edit = .cost(nil) }
                Button("Payment stage") { edit = .stage(nil) }
            }.accessibilityIdentifier("addPlanTerm")
        }
        .disabled(plan.archived || !ledger.canSave || hidden)
        .sheet(item: $edit) { term in
            MacTermEditor(ledger: ledger, plan: plan, life: life, currency: currency, term: term)
                .modifier(MacSheetPrivacy())
        }
    }
}

private struct MacTermEditor: View {
    let ledger: MacLedger
    let plan: NativePlan
    let life: MacLife
    let currency: Currency
    let term: MacSpendingTerms.Term
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden
    @State private var name = ""
    @State private var amount = ""
    @State private var quantity = 1
    @State private var required = true
    @State private var included = false
    @State private var costKind = CostKind.item
    @State private var frequency = NativePlanCostFrequency.once
    @State private var kind = NativePlanStageKind.payment
    @State private var date = Date()
    @State private var note = ""
    @State private var dated = false
    @State private var refundable = false
    @State private var failed = false
    @State private var saving = false

    private var current: Bool {
        !hidden && ledger.life?.scope == life.scope && ledger.life?.book.revision == life.book.revision
    }

    var body: some View {
        VStack {
            Form {
                if current {
                    TextField("Name", text: $name).accessibilityIdentifier("termName")
                    TextField("Amount", text: $amount).accessibilityIdentifier("termAmount")
                    LabeledContent("Currency", value: currency.code)
                    switch term {
                    case .cost: cost
                    case .stage: stage
                    }
                    if failed { Text("Check the plan, linked payments and the money set aside.") }
                } else {
                    Text("The book changed. Close this window and try again.")
                }
            }.formStyle(.grouped)
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") { Task { await save() } }.keyboardShortcut(.defaultAction)
                    .disabled(!current || !ledger.canSave || name.isEmpty).id(life.book.revision)
            }.padding()
        }
        .frame(width: 420, height: 460).onAppear { load() }
        .disabled(saving).interactiveDismissDisabled(saving)
    }

    @ViewBuilder private var cost: some View {
        Picker("Type", selection: $costKind) {
            Text("Item").tag(CostKind.item)
            Text("Tax").tag(CostKind.tax)
            Text("Fee").tag(CostKind.fee)
            Text("Delivery").tag(CostKind.delivery)
            Text("Contingency").tag(CostKind.contingency)
            Text("Refundable deposit").tag(CostKind.deposit)
            Text("Running cost").tag(CostKind.runningCost)
        }
        Picker("Frequency", selection: $frequency) {
            Text("Once").tag(NativePlanCostFrequency.once)
            Text("Monthly").tag(NativePlanCostFrequency.monthly)
            Text("Yearly").tag(NativePlanCostFrequency.yearly)
        }
        Stepper(value: $quantity, in: 1...99) {
            LabeledContent("Quantity", value: quantity.formatted(.number.locale(locale)))
        }
        Toggle("Required", isOn: $required)
        Toggle("Included in price", isOn: $included)
    }

    @ViewBuilder private var stage: some View {
        Picker("Type", selection: $kind) {
            Text("Refundable deposit").tag(NativePlanStageKind.deposit)
            Text("Payment").tag(NativePlanStageKind.payment)
            Text("Balance").tag(NativePlanStageKind.balance)
        }
        Toggle("Due date", isOn: $dated)
        if dated { DatePicker("Date", selection: $date, displayedComponents: .date) }
        Toggle("Refundable", isOn: $refundable)
        TextField("Note", text: $note)
    }

    private func load() {
        let value: Money?
        switch term {
        case .cost(let line):
            guard let line else { return }
            name = line.name
            quantity = line.quantity
            required = line.required
            included = line.includedInPrice
            frequency = line.frequency
            costKind = line.kind
            value = line.price
        case .stage(let stage):
            guard let stage else { return }
            name = stage.name
            kind = stage.kind
            refundable = stage.refundable
            note = stage.bookingNote ?? ""
            if let day = stage.dueDate, let instant = MacWorkDraft.date(day) { date = instant; dated = true }
            value = stage.amount
        }
        amount = value?.amount.canonicalString.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".") ?? ""
    }

    private func apply(to next: inout NativePlan) throws {
        let price = amount.isEmpty ? nil : try LocalizedMoneyInput.parse(amount, currency: currency, locale: locale)
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        switch term {
        case .cost(let old):
            let item = NativePlanCost(
                id: old?.id ?? .init(), name: title, kind: costKind, required: required, quantity: quantity,
                price: price, includedInPrice: included, frequency: frequency)
            if let index = next.costs.firstIndex(where: { $0.id == item.id }) {
                next.costs[index] = item
            } else {
                next.costs.append(item)
            }
        case .stage(let old):
            guard let price else { throw DomainValidationError.invalidValue("stage amount") }
            let item = NativePlanStage(
                id: old?.id ?? .init(), name: title, kind: kind, amount: price,
                dueDate: dated ? MacFinancialDateText.localDay(date) : nil, refundable: refundable,
                bookingNote: note.isEmpty ? nil : note)
            if let index = next.stages.firstIndex(where: { $0.id == item.id }) {
                next.stages[index] = item
            } else {
                next.stages.append(item)
            }
        }
        next.updatedAt = max(next.createdAt, Date())
    }

    private func save() async {
        guard current, !saving else { return }
        var book = life.book
        guard let index = book.plans.firstIndex(where: { $0.id == plan.id }) else { return }
        saving = true
        defer { saving = false }
        do {
            try apply(to: &book.plans[index])
            try book.validate()
            guard await ledger.saveLife(book, scope: life.scope) else { failed = true; return }
            dismiss()
        } catch { failed = true }
    }
}
