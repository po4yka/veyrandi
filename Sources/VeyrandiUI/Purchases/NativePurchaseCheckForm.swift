#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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

    struct NativePurchaseCheckForm: View {
        let session: NativePurchaseSession
        var plan: NativePlan?
        var prefill: NativePurchaseCheckPrefill?
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.amountsHidden) private var hidden
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession
        @State private var name = ""
        @State private var note = ""
        @State private var amount = ""
        @State private var currency: Currency?
        @State private var drafts = NativeCurrencyDraft<(String, String, String)>()
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State private var repeats: NativeRepeat?
        @State private var inParts = false
        @State private var parts = NativePartsFields()
        @State private var failed = false
        @State private var rateEditor: NativeManualRateEditorSelection?
        @State private var waitID = UUID()
        @State private var newPlan = UUID()
        @State private var buying: NativePurchaseWait?
        @State private var budgetEditor: NativeBudgetInputItem?
        @State private var payBasis = false
        @State private var scenario = false

        var body: some View {
            let check = self.check
            NavigationStack {
                LumenForm {
                    inputSection
                    NativePartsSection(enabled: $inParts, fields: $parts, now: ledger.now(), issue: partsIssue)
                        .id("parts.\(currency?.code ?? "")")
                    if let check {
                        NativePurchaseCheckLines(
                            check: check, similarRecords: similarRecords,
                            setBudget: { budgetEditor = newBudget() },
                            setPayBasis: { payBasis = true },
                            setScenario: { scenario = true },
                            addRate: { rateEditor = .init(previous: nil, missing: $0) }
                        )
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
                .navigationDestination(for: ShellRoute.self) { ShellRouteView(route: $0) }
                .navigationDestination(isPresented: $payBasis) { NativePurchasePatternsPage(session: session) }
                .navigationDestination(isPresented: $scenario) { NativeIndependencePage(session: session) }
            }
            .interactiveDismissDisabled()
            .sheet(item: $budgetEditor) { input in
                NativeBudgetForm(input: input.value, locale: locale, draft: nil)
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
                TextField(text: $name) { Text.shell("Item").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.purchases.check.name")
                NativeLifeAmountField(title: "Price", text: $amount, identifier: "native.purchases.check.price")
                    .id("price.\(currency?.code ?? "")")
                Picker(selection: Binding(get: { currency }, set: chooseCurrency)) {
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
                TextField(text: $note, axis: .vertical) {
                    Text.shell("Link or note").foregroundStyle(Lumen.secondaryInk)
                }
                .textContentType(.URL)
                .accessibilityIdentifier("native.purchases.check.note")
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

    }

    extension NativePurchaseCheckForm {
        private func chooseCurrency(_ next: Currency?) {
            guard next != currency else { return }
            (amount, parts.fees, parts.interest) = drafts.change(
                from: currency, to: next, current: (amount, parts.fees, parts.interest), empty: ("", "", ""))
            currency = next
        }

        private var currencies: [Currency] {
            var seen: Set<String> = []
            return (ledger.book?.units ?? []).filter { $0.metadata.state.isActive }.map(\.currency)
                .filter { seen.insert($0.code).inserted }
        }

        private var price: Money? {
            guard let currency, let money = LocalizedMoneyInput.money(amount, currency: currency, locale: locale),
                money.amount > .zero
            else { return nil }
            return money
        }

        private var payJob: NativeJob? {
            guard let id = session.book.settings.payJob else { return nil }
            return life?.book?.jobs.first { $0.id == id && !$0.archived }
        }

        private var similarRecords: [EntityID<LedgerEvent>] {
            guard let price, let book = ledger.book, let today = ledger.financialDay(referenceDate) else {
                return []
            }
            let payees = NativePurchaseEnvelopes.payees(named: name.trimmingCharacters(in: .whitespaces), in: book)
            let input = NativePurchaseCheckInput(price: price, category: category, payees: payees)
            return NativePurchaseChecks.similarRecordsIfAvailable(input, ledger: book, today: today)
        }

        private var partsIssue: LocalizedStringKey? {
            guard inParts, let currency else { return nil }
            return parts.issue(currency: currency, locale: locale)
        }

        private var terms: NativePayInParts? {
            guard inParts, let price else { return nil }
            return parts.terms(currency: price.currency, locale: locale, now: ledger.now())
        }

        private var check: NativePurchaseCheck? {
            guard !inParts || terms != nil, let price, let read = ledger.financialRead,
                let today = ledger.financialDay(referenceDate)
            else { return nil }
            let payees = NativePurchaseEnvelopes.payees(
                named: name.trimmingCharacters(in: .whitespaces), in: read.ledger)
            let input = NativePurchaseCheckInput(
                price: price, category: category, payees: payees,
                reportingCurrency: currencySession?.value?.reportingCurrency, repeats: repeats, parts: terms,
                payJob: payJob)
            return NativePurchaseChecks.evaluateIfAvailable(
                input,
                context: .init(
                    read: read, rates: currencySession?.value?.activeRates, book: session.book, today: today,
                    now: ledger.now()))
        }
    }

    struct NativeBudgetInputItem: Identifiable {
        let id = UUID()
        let value: NativeBudgetInput
    }

    extension NativePurchaseCheckForm {
        fileprivate func newBudget() -> NativeBudgetInputItem? {
            guard let day = ledger.financialDay(referenceDate), let end = day.addingDaysIfInRange(365) else {
                return nil
            }
            return .init(value: .init(spaceID: ledger.spaceID, anchor: day, horizonEnd: end))
        }

        private var planID: UUID { plan?.id ?? newPlan }

        private var canSaveParts: Bool { plan.map { $0.costs.isEmpty && $0.stages.isEmpty } ?? true }

        private func fill() {
            if let prefill, name.isEmpty {
                name = prefill.name
                category = prefill.category
                if let price = prefill.price {
                    currency = price.currency
                    if !hidden { amount = LocalizedMoneyInput.text(price, locale: locale) }
                }
            }
            currency = currency ?? plan?.currency ?? currencies.first
            guard let plan, name.isEmpty else { return }
            name = plan.name
            category = plan.category
            if !hidden, let estimate = plan.estimate { amount = LocalizedMoneyInput.text(estimate, locale: locale) }
        }

        private func wait(_ check: NativePurchaseCheck, outcome: NativeWaitOutcome?, days: Int) throws
            -> NativePurchaseWait
        {
            let now = ledger.now()
            var wait = try NativePurchaseWait(
                id: waitID, plan: planID, name: name, price: check.price, category: category, startedAt: now,
                tierDays: days, timeZoneIdentifier: TimeZone.current.identifier,
                note: note.trimmingCharacters(in: .whitespacesAndNewlines))
            wait.parts = terms
            if let outcome { try wait.decide(outcome, desire: nil, at: now) }
            return wait
        }

        private func decide(_ check: NativePurchaseCheck, outcome: NativeWaitOutcome?, days: Int) async {
            let wait: NativePurchaseWait
            do {
                wait = try self.wait(check, outcome: outcome, days: days)
            } catch {
                failed = true
                return
            }
            guard await session.save(wait, life: life, ledger: ledger, referenceDate: referenceDate) else {
                failed = true
                return
            }
            if outcome == .bought(event: nil) { buying = wait } else { dismiss() }
        }

        private func saveInstallment(_ check: NativePurchaseCheck) async {
            guard let terms else {
                failed = true
                return
            }
            let wait: NativePurchaseWait
            let plan: NativePlan
            do {
                wait = try self.wait(check, outcome: .bought(event: nil), days: 0)
                plan = try NativePurchasePlans.installmentPlan(for: wait, terms: terms, names: names, at: ledger.now())
            } catch {
                failed = true
                return
            }
            guard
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
