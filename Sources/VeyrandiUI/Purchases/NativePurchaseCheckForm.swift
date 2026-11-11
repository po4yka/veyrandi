#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Add chooser's way into a purchase check: a section that opens the check over the chooser.
    struct NativePurchaseCheckEntry: View {
        @Environment(\.nativePurchases) private var purchases
        @Environment(ShellState.self) private var shell
        @State private var checking = false

        var body: some View {
            if purchases != nil || shell.selection == .planning {
                Section {
                    if shell.selection == .planning { NativePlanAheadEntries() }
                    if let purchases { check(purchases) }
                } header: {
                    Text.shell("Plan ahead")
                }
            }
        }

        private func check(_ purchases: NativePurchaseSession) -> some View {
                    Button {
                        checking = true
                    } label: {
                        Label {
                            Text.shell("Check a purchase")
                        } icon: {
                            Image(systemName: "cart")
                        }
                    }
                    .accessibilityIdentifier("native.entry.checkPurchase")
                    .sheet(isPresented: $checking) { NativePurchaseCheckForm(session: purchases) }
        }
    }

    /// Check a purchase (F-260, F-269). The check is read-only; only Buy now, Wait, Skip, or Save installment plan
    /// writes a decision and its purchase plan. Checking from a plan page decides for that plan.
    struct NativePurchaseCheckForm: View {
        let session: NativePurchaseSession
        var plan: NativePlan?
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.amountsHidden) private var hidden
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession
        @State private var name = ""
        @State private var amount = ""
        @State private var currency: Currency?
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State private var repeats: NativeRepeat?
        @State private var inParts = false
        @State private var parts = NativePartsFields()
        @State private var failed = false
        @State private var rateEditor: NativeManualRateEditorSelection?
        /// One decision for each open form, so a retry after a failed save writes the same plan and wait.
        @State private var waitID = UUID()
        @State private var newPlan = UUID()
        @State private var buying: NativePurchaseWait?

        var body: some View {
            let check = self.check
            NavigationStack {
                Form {
                    inputSection
                    NativePartsSection(enabled: $inParts, fields: $parts)
                    if let check {
                        NativePurchaseCheckLines(check: check) { rateEditor = .init(previous: nil, missing: $0) }
                    }
                    decisions(check)
                    if failed { Text.shell("Check the item and the price.") }
                }
                .navigationTitle(Text.shell("Check a purchase"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Close")
                        }
                    }
                }
                .onAppear(perform: fill)
            }
            .sheet(
                item: $buying, onDismiss: { dismiss() },
                content: { NativeWaitDecisionSheet(session: session, wait: $0) }
            )
            .sheet(item: $rateEditor) { selection in
                if let currencySession {
                    NativeCurrencyRateEditor(session: currencySession, selection: selection, inputLocale: locale)
                }
            }
        }

        private var inputSection: some View {
            Section {
                TextField(text: $name) { Text.shell("Item") }
                    .accessibilityIdentifier("native.purchases.check.name")
                TextField(text: $amount) { Text.shell("Price") }
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("native.purchases.check.price")
                Picker(selection: $currency) {
                    ForEach(currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityIdentifier("native.purchases.check.currency")
                Picker(selection: $category) {
                    Text.shell("None").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                        Text(verbatim: $0.name).tag(Optional($0.id))
                    }
                } label: {
                    Text.shell("Category")
                }
                .accessibilityIdentifier("native.purchases.check.category")
                Picker(selection: $repeats) {
                    Text.shell("Does not repeat").tag(NativeRepeat?.none)
                    Text.shell("Every week").tag(Optional(NativeRepeat.weekly))
                    Text.shell("Every month").tag(Optional(NativeRepeat.monthly))
                    Text.shell("Every year").tag(Optional(NativeRepeat.yearly))
                } label: {
                    Text.shell("Repeats")
                }
            }
        }

        @ViewBuilder private func decisions(_ check: NativePurchaseCheck?) -> some View {
            if let check {
                if let parts = check.parts, case .value = parts, canSaveParts {
                    Section {
                        Button {
                            Task { await saveInstallment(check) }
                        } label: {
                            Text.shell("Save installment plan")
                        }
                        .disabled(session.isSaving || name.trimmingCharacters(in: .whitespaces).isEmpty)
                        .accessibilityIdentifier("native.purchases.check.saveParts")
                    }
                }
                Section {
                    HStack(spacing: 12) {
                        decision("Buy now") { await decide(check, outcome: .bought(event: nil), days: 0) }
                        if case .value(let days) = check.waitDays, days > 0 {
                            decision("Wait \(days) days") { await decide(check, outcome: nil, days: days) }
                        }
                        decision("Skip") { await decide(check, outcome: .skipped, days: 0) }
                    }
                } footer: {
                    switch check.waitDays {
                    case .value(0): Text.shell("No wait is needed at this price.")
                    case .value: EmptyView()
                    case .unavailable(let reason):
                        NativeCheckGapText.wait(reason, .init(locale: locale, hidden: false))
                    }
                }
            }
        }

        private func decision(_ title: LocalizedStringKey, action: @escaping () async -> Void) -> some View {
            Button {
                Task { await action() }
            } label: {
                Text.shell(title).frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .disabled(session.isSaving || name.trimmingCharacters(in: .whitespaces).isEmpty)
        }

        private var currencies: [Currency] {
            var seen: Set<String> = []
            return (ledger.book?.units ?? []).filter { $0.metadata.state.isActive }.map(\.currency)
                .filter { seen.insert($0.code).inserted }
        }

        private var price: Money? {
            guard let currency, let money = try? LocalizedMoneyInput.parse(amount, currency: currency, locale: locale),
                money.amount > .zero
            else { return nil }
            return money
        }

        private var terms: NativePayInParts? {
            guard inParts, let price else { return nil }
            return parts.terms(currency: price.currency, locale: locale)
        }

        private var check: NativePurchaseCheck? {
            guard let price, let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate)
            else { return nil }
            let payees = NativePurchaseEnvelopes.payees(
                named: name.trimmingCharacters(in: .whitespaces), in: read.ledger)
            let input = NativePurchaseCheckInput(
                price: price, category: category, payees: payees,
                reportingCurrency: currencySession?.value?.reportingCurrency, repeats: repeats, parts: terms)
            return try? NativePurchaseChecks.evaluate(
                input, read: read, rates: currencySession?.value?.activeRates, book: session.book, today: today,
                commitments: Date())
        }
    }

    extension NativePurchaseCheckForm {
        private var planID: UUID { plan?.id ?? newPlan }

        /// A plan with its own costs or stages keeps them; its payments are edited on the plan page.
        private var canSaveParts: Bool { plan.map { $0.costs.isEmpty && $0.stages.isEmpty } ?? true }

        private func fill() {
            currency = currency ?? plan?.currency ?? currencies.first
            guard let plan, name.isEmpty else { return }
            name = plan.name
            category = plan.category
            if !hidden, let estimate = plan.estimate { amount = LocalizedMoneyInput.text(estimate, locale: locale) }
        }

        private func wait(_ check: NativePurchaseCheck, outcome: NativeWaitOutcome?, days: Int) throws
            -> NativePurchaseWait
        {
            let now = Date()
            var wait = try NativePurchaseWait(
                id: waitID, plan: planID, name: name, price: check.price, category: category, startedAt: now,
                tierDays: days, timeZoneIdentifier: TimeZone.current.identifier)
            wait.parts = terms
            if let outcome { try wait.decide(outcome, desire: nil, at: now) }
            return wait
        }

        private func decide(_ check: NativePurchaseCheck, outcome: NativeWaitOutcome?, days: Int) async {
            guard let wait = try? wait(check, outcome: outcome, days: days),
                await session.save(wait, life: life, ledger: ledger, referenceDate: referenceDate)
            else {
                failed = true
                return
            }
            // Buy now shows the matching records before anything else; the sheet closes this form with it.
            if outcome == .bought(event: nil) { buying = wait } else { dismiss() }
        }

        private func saveInstallment(_ check: NativePurchaseCheck) async {
            guard let terms, let wait = try? wait(check, outcome: .bought(event: nil), days: 0),
                let plan = try? NativePurchasePlans.installmentPlan(
                    for: wait, terms: terms, names: names, at: Date()),
                await session.save(wait, installment: plan, life: life, ledger: ledger, referenceDate: referenceDate)
            else {
                failed = true
                return
            }
            dismiss()
        }

        private var names: NativeInstallmentNames {
            let (bundle, locale) = (VeyrandiTypography.localizationBundle, locale)
            return .init(
                fees: String(localized: "Fees", bundle: bundle, locale: locale),
                interest: String(localized: "Interest", bundle: bundle, locale: locale),
                payment: { String(localized: "Payment \($0) of \($1)", bundle: bundle, locale: locale) })
        }
    }
#endif
