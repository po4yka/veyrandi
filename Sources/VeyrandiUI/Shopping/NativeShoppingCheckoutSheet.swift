#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeShoppingCheckoutSheet: View {
        let session: NativeLifeSession
        let list: NativeShoppingList
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) var dismiss
        @State private var amount = ""
        @State private var unitID: EntityID<AccountUnit>?
        @State private var date: Date
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State var prepared: NativeShoppingCheckoutPrepared?
        @State var retained = false
        @State var busy = false
        @State var saved = false
        @State var unknown = false
        @State var error: String.LocalizationValue?
        @State private var loaded = false
        @AccessibilityFocusState private var outcomeFocused: Bool

        init(session: NativeLifeSession, list: NativeShoppingList, now: Date) {
            self.session = session
            self.list = list
            _date = State(initialValue: now)
        }

        var body: some View {
            NavigationStack {
                LumenForm {
                    if saved {
                        Text.shell("Checkout recorded").accessibilityFocused($outcomeFocused)
                            .accessibilityIdentifier("native.life.checkout.saved")
                    } else {
                        fields
                        if let prepared { reviewRows(prepared) }
                    }
                    if let error {
                        LumenWords(error).foregroundStyle(Color("OverviewNegative", bundle: .presentation))
                            .accessibilityFocused($outcomeFocused)
                            .accessibilityIdentifier("native.life.checkout.error")
                    }
                    actions
                }
                .navigationTitle(Text.shell("Review checkout"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell(saved ? "Done" : "Cancel")
                        }
                        .disabled(busy || unknown)
                        .accessibilityIdentifier("native.life.checkout.close")
                    }
                }
                .onAppear(perform: load)
                .onChange(of: saved) { _, _ in outcomeFocused = true }
                .onChange(of: error) { _, new in outcomeFocused = new != nil }
            }
            .interactiveDismissDisabled(busy || unknown || (prepared != nil && !saved))
        }

        private var estimate: Money? { NativeShoppingEstimate.ifAvailable(list)?.total }
        private var units: [(unit: AccountUnit, name: String)] { NativeLifeFormat.units(ledger.book) }
        private var unit: AccountUnit? { units.first { $0.unit.id == unitID }?.unit }
        private var today: FinancialDate? { ledger.financialDay(referenceDate) }

        private func accountLabel(_ choice: (unit: AccountUnit, name: String)) -> String {
            guard hidden else { return choice.name }
            guard let book = ledger.book else { return Localizer(locale: locale)("Unavailable") }
            return NativeAccountUnitLabel.displayText(
                for: .init(spaceID: book.spaceID, id: choice.unit.id), in: book, hidden: true, locale: locale)
        }

        private var accountSelection: Binding<EntityID<AccountUnit>?> {
            Binding(
                get: { unitID },
                set: { id in
                    let next = units.first { $0.unit.id == id }?.unit.currency
                    amount = LocalizedMoneyInput.retained(amount, from: unit?.currency, to: next)
                    unitID = id
                })
        }

        @ViewBuilder private var fields: some View {
            Section {
                TextField(text: $amount) { Text.shell("Actual checkout").foregroundStyle(Lumen.secondaryInk) }
                    .fieldKeyboard(.decimalPad)
                    .accessibilityIdentifier("native.life.checkout.amount")
                Picker(selection: accountSelection) {
                    ForEach(units, id: \.unit.id) { choice in
                        Text(verbatim: accountLabel(choice)).tag(Optional(choice.unit.id))
                    }
                } label: {
                    Text.shell("Cash account")
                }
                .accessibilityIdentifier("native.life.checkout.account")
                DatePicker(
                    selection: $date, in: ...(today.flatMap(NativeFinancialDay.display) ?? ledger.now()),
                    displayedComponents: .date
                ) {
                    Text.shell("Purchase date")
                }
                NativeLifeCategoryPicker(title: "Category \u{00B7} optional", none: "None", category: $category)
            }
            .disabled(prepared != nil)
        }

        private func reviewRows(_ prepared: NativeShoppingCheckoutPrepared) -> some View {
            Section {
                NativeLifeMoneyRow(
                    title: "Retained estimate", value: prepared.checkout.estimate, missing: "Estimate incomplete",
                    identifier: "native.life.checkout.estimate")
                NativeLifeMoneyRow(
                    title: "Actual checkout", value: prepared.checkout.amount,
                    identifier: "native.life.checkout.actual")
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        let decrease = Localizer(locale: locale).money(prepared.checkout.amount)
                        Text.shell("\(prepared.account) will decrease by \(decrease)")
                    }
                } label: {
                    Text.shell("Account balances")
                }
                .accessibilityElement(children: .combine)
            } header: {
                Text.shell("Review changes")
            }
        }

        @ViewBuilder private var actions: some View {
            if !saved {
                Section {
                    if prepared == nil {
                        NativeLifePrimaryButton(title: "Review", identifier: "native.life.checkout.prepare") {
                            prepare()
                        }
                        .disabled(ledger.financialRead == nil)
                    } else {
                        NativeLifePrimaryButton(
                            title: unknown ? "Check save status" : "Record checkout",
                            identifier: "native.life.checkout.save"
                        ) {
                            Task { await record() }
                        }
                        .disabled(busy || ledger.isSaving || ledger.isLoading || session.isSaving)
                        if error != nil, !unknown {
                            Button {
                                Task { await reviewAgain() }
                            } label: {
                                Text.shell("Review again").frame(minHeight: 44)
                            }
                            .disabled(busy)
                            .accessibilityIdentifier("native.life.checkout.again")
                        }
                    }
                }
            }
        }

    }

    extension NativeShoppingCheckoutSheet {
        private func load() {
            guard !loaded else { return }
            loaded = true
            if let day = today.flatMap(NativeFinancialDay.display) { date = day }
            let preferred = units.first { $0.unit.currency == list.currency } ?? units.first
            unitID = preferred?.unit.id
            if !hidden, let estimate, estimate.currency == preferred?.unit.currency, estimate.isPositive {
                amount = NativeLifeFormat.input(estimate, locale: locale)
            }
        }

        private func prepare() {
            error = nil
            guard let read = ledger.financialRead else {
                error = "Could not save"
                return
            }
            guard let unit else {
                error = Self.message(.account)
                return
            }
            guard let today, let day = NativeFinancialDay.from(date) else {
                error = "Choose a valid date."
                return
            }
            guard let money = LocalizedMoneyInput.money(amount, currency: unit.currency, locale: locale) else {
                error = "Enter a valid amount."
                return
            }
            let input = NativeShoppingCheckoutFlow.Input(amount: money, unit: unit.id, date: day, category: category)
            do {
                try NativeShoppingCheckoutFlow.check(input, list: list, book: read.ledger, today: today)
                let checkout = NativeShoppingCheckout(
                    amount: money, unit: unit.id, date: day, estimate: estimate, createdAt: ledger.now())
                let command = try NativeShoppingCheckoutFlow.command(
                    for: checkout, list: list, category: category, book: read.ledger, stamp: (ledger.deviceID, today))
                let account = units.first { $0.unit.id == unit.id }?.name ?? ""
                prepared = .init(checkout: checkout, command: command, basis: read.basis, account: account)
            } catch let failure as NativeShoppingCheckoutFlow.InputError {
                error = Self.message(failure)
            } catch {
                self.error = "Could not save"
            }
        }

        static func message(_ failure: NativeShoppingCheckoutFlow.InputError) -> String.LocalizationValue {
            switch failure {
            case .alreadyRecorded: "This purchase is already recorded. Open its expense."
            case .futureDate: "The purchase date cannot be in the future."
            case .account: "Choose a cash account in this currency."
            case .amount: "Enter a valid amount."
            case .category: "Choose an expense category."
            }
        }
    }

    struct NativeShoppingCheckoutPrepared {
        let checkout: NativeShoppingCheckout
        let command: LedgerCommand
        let basis: CalculationReadBasis
        let account: String
    }
#endif
