import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacShoppingDetail: View {
    let ledger: MacLedger
    let life: MacLife
    let list: NativeShoppingList
    let read: FinancialEngineRead
    let request: MacReport.Request
    @Environment(\.locale) private var locale
    @State private var edit: MacShoppingEdit?
    @State private var review: MacShoppingReview?
    @State private var removing: NativeShoppingItem?
    @State private var reversing = false
    @State private var reason = ""
    @State private var unit: EntityID<AccountUnit>?
    @State private var amount = ""
    @State private var day = Date()
    @State private var failed = false
    @State private var busy = false

    private var estimate: NativeShoppingEstimate? { .ifAvailable(list) }
    private var units: [AccountUnit] {
        read.ledger.units.filter { unit in
            unit.metadata.state.isActive && unit.currency == list.currency
                && read.ledger.accounts.contains { $0.id == unit.account.id && $0.metadata.state.isActive }
        }
    }

    var body: some View {
        if let note = list.note { Text(verbatim: note) }
        Section("Shopping list") {
            ForEach(list.items) { item in
                HStack {
                    Toggle(
                        item.name,
                        isOn: Binding(
                            get: { item.inBasket },
                            set: { checked in
                                change(item) { $0.inBasket = checked }
                            }))
                    Text(item.quantity.decimalValue, format: .number)
                    Text(verbatim: item.unit)
                    Spacer()
                    LumenMoneyText(money: item.unitPrice, currency: list.currency, size: .row)
                    Button("Edit") { edit = .init(life: life, list: list, item: item) }
                    Button("Remove") { removing = item }
                }
            }
            Button("Add item") { edit = .init(life: life, list: list, item: nil) }
                .accessibilityIdentifier("shoppingAdd")
        }
        .disabled(list.pendingCheckout != nil || list.recordedCheckout != nil || busy)
        .sheet(item: $edit) { current in
            MacShoppingEditor(ledger: ledger, edit: current).modifier(MacSheetPrivacy())
        }
        .confirmationDialog(
            "Remove the item?",
            isPresented: Binding(
                get: { removing != nil },
                set: { if !$0 { removing = nil } }), presenting: removing
        ) { item in
            Button("Remove", role: .destructive) {
                run {
                    await ledger.updateLife(life) { book in
                        guard let index = book.shoppingLists.firstIndex(where: { $0.id == list.id }) else {
                            throw DomainValidationError.conflict
                        }
                        book.shoppingLists[index].items.removeAll { $0.id == item.id }
                    }
                }
            }
        }
        Section("Basket") {
            if let estimate {
                LabeledContent("Estimate") {
                    LumenMoneyText(money: estimate.total, currency: list.currency, size: .row, estimated: true)
                        .accessibilityIdentifier("basketEstimate")
                }
                if !estimate.unknownPrices.isEmpty {
                    LabeledContent("Known subtotal") { LumenMoneyText(money: estimate.knownSubtotal, size: .row) }
                }
            } else {
                Text("Unavailable")
            }
            if let pending = list.pendingCheckout {
                LumenMoneyText(money: pending.amount, size: .row)
                Button("Retry") { run { await ledger.resolveShopping(list, in: life, cancel: false) } }
                Button("Review again") { run { await ledger.resolveShopping(list, in: life, cancel: true) } }
            } else if let checkout = list.recordedCheckout {
                LabeledContent("Recorded") { LumenMoneyText(money: checkout.amount, size: .row) }
                TextField("Correction reason", text: $reason)
                Button("Reverse checkout") { reversing = true }.disabled(
                    DomainText.label(reason, maximumLength: 200) == nil
                )
                .confirmationDialog("Move the linked expense to Trash?", isPresented: $reversing) {
                    Button("Reverse checkout", role: .destructive) {
                        run { await ledger.reverseShopping(list, in: life, read: read, reason: reason) }
                    }
                }
            } else {
                checkoutFields
            }
            if failed { Text("Check the amount, account and save status before you try again.") }
        }.disabled(busy)
    }

    @ViewBuilder private var checkoutFields: some View {
        Picker("Account", selection: $unit) {
            Text("Choose").tag(EntityID<AccountUnit>?.none)
            ForEach(units, id: \.id) { current in
                if let account = read.ledger.accounts.first(where: { $0.id == current.account.id }) {
                    Text(verbatim: account.name).tag(Optional(current.id))
                }
            }
        }
        DatePicker("Date", selection: $day, displayedComponents: .date)
        TextField("Actual amount", text: $amount).accessibilityIdentifier("shoppingAmount")
        Button("Review expense") { prepare() }.disabled(unit == nil || amount.isEmpty)
            .confirmationDialog(
                "Record expense?",
                isPresented: Binding(
                    get: { review != nil },
                    set: { if !$0 { review = nil } }), presenting: review
            ) { value in
                Button("Record expense") { run { await ledger.recordShopping(value) } }
            } message: { value in
                Text(
                    LumenFigureParts.parts(
                        value.checkout.amount, currency: list.currency, hidden: false, signed: false, locale: locale))
            }
            .onAppear { if units.count == 1 { unit = units.first?.id } }
    }

    private func prepare() {
        do {
            guard let unit, let date = MacFinancialDateText.localDay(day), let device = ledger.session?.deviceID else {
                failed = true
                return
            }
            let money = try LocalizedMoneyInput.parse(amount, currency: list.currency, locale: locale)
            try NativeShoppingCheckoutFlow.check(
                .init(amount: money, unit: unit, date: date), list: list, book: read.ledger, today: request.today)
            let checkout = NativeShoppingCheckout(
                amount: money, unit: unit, date: date, estimate: estimate?.total, createdAt: Date())
            let command = try NativeShoppingCheckoutFlow.command(
                for: checkout, list: list, category: nil, book: read.ledger,
                stamp: (device, request.today))
            failed = false
            review = .init(list: list, life: life, read: read, checkout: checkout, command: command)
        } catch { failed = true }
    }

    private func change(_ item: NativeShoppingItem, action: @escaping (inout NativeShoppingItem) -> Void) {
        run {
            await ledger.updateLife(life) { book in
                guard let index = book.shoppingLists.firstIndex(where: { $0.id == list.id }),
                    let itemIndex = book.shoppingLists[index].items.firstIndex(where: { $0.id == item.id })
                else { throw DomainValidationError.conflict }
                action(&book.shoppingLists[index].items[itemIndex])
            }
        }
    }

    private func run(_ action: @escaping @MainActor () async -> Bool) {
        guard !busy else { return }
        busy = true
        Task {
            failed = !(await action()); busy = false
        }
    }
}

struct MacShoppingEdit: Identifiable {
    let id = UUID()
    let life: MacLife
    let list: NativeShoppingList
    let item: NativeShoppingItem?
}

struct MacShoppingEditor: View {
    let ledger: MacLedger
    let edit: MacShoppingEdit
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var unit = ""
    @State private var quantity = "1"
    @State private var price = ""
    @State private var discount = ""
    @State private var tax = ""
    @State private var basket = false
    @State private var failed = false

    var body: some View {
        VStack {
            Form {
                TextField("Name", text: $name).accessibilityIdentifier("shoppingName")
                TextField("Quantity", text: $quantity)
                TextField("Unit", text: $unit)
                TextField("Unit price", text: $price).accessibilityIdentifier("shoppingPrice")
                TextField("Discount", text: $discount)
                TextField("Tax, %", text: $tax)
                Toggle("In basket", isOn: $basket).toggleStyle(.checkbox).macSolidTint()
            }.formStyle(.grouped)
            if failed { Text("Check the quantity, price, discount and tax.") }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") { save() }.keyboardShortcut(.defaultAction).accessibilityIdentifier("shoppingSave")
            }.padding()
        }.frame(width: 430, height: 418)
            .onAppear {
                unit = String(localized: LocalizedStringResource("pieces", locale: locale))
                guard let item = edit.item else { return }
                let input = MacLifeInput(locale: locale)
                name = item.name
                quantity = input.text(item.quantity)
                unit = item.unit
                price = input.text(item.unitPrice?.amount)
                discount = input.text(item.discount?.amount)
                tax = input.text(item.taxPercent)
                basket = item.inBasket
            }
    }

    private func save() {
        let input = MacLifeInput(locale: locale)
        Task {
            let accepted = await ledger.updateLife(edit.life) { book in
                guard let index = book.shoppingLists.firstIndex(where: { $0.id == edit.list.id }),
                    let label = DomainText.label(name, maximumLength: 80)
                else { throw DomainValidationError.conflict }
                let currency = edit.list.currency
                var item = edit.item ?? NativeShoppingItem(name: label)
                item.name = label
                item.quantity = try input.number(quantity)
                item.unit = unit
                item.unitPrice = try input.money(price, currency)
                item.discount = try input.money(discount, currency)
                item.taxPercent = tax.isEmpty ? nil : try input.number(tax)
                item.inBasket = basket
                guard NativeShoppingEstimate.discountExceedsLineIfAvailable(item) == false else {
                    throw DomainValidationError.invalidValue("discount")
                }
                if let itemIndex = book.shoppingLists[index].items.firstIndex(where: { $0.id == item.id }) {
                    book.shoppingLists[index].items[itemIndex] = item
                } else {
                    book.shoppingLists[index].items.append(item)
                }
            }
            if accepted { dismiss() } else { failed = true }
        }
    }
}
