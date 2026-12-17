#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation
    struct NativePurchaseCheckForm: View {
        @Environment(RouteDestination.self) private var destination
        let session: NativePurchaseSession
        var plan: NativePlan?
        var prefill: NativePurchaseCheckPrefill?
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.amountsHidden) var hidden
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession
        @State var initial: Fields?
        @State var name = ""
        @State var note = ""
        @State var amount = ""
        @State var currency: Currency?
        @State var category: EntityID<VeyrandiCore.Category>?
        @State var repeats: NativeRepeat?
        @State var inParts = false
        @State var parts = NativePartsFields()
        @State private var drafts = NativeCurrencyDraft<(String, String, String)>()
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
                .accessibilityIdentifier("native.purchases.inputForm")
                .navigationTitle(Text.shell("Check a purchase"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        NativePurchaseCancel(edited: edited, saving: session.isSaving)
                            .accessibilityIdentifier("native.purchases.check.cancel")
                    }
                }
                .onAppear(perform: fill)
                .navigationDestination(for: ShellRoute.self) { destination.render($0) }
                .navigationDestination(isPresented: $payBasis) { NativePurchasePatternsPage(session: session) }
                .navigationDestination(isPresented: $scenario) { NativeIndependencePage(session: session) }
            }
            .interactiveDismissDisabled(edited || session.isSaving)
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
                    case .unavailable(.missingRate(let rate))
                    where hidden && check.missingRate(includingTotal: false) == rate:
                        EmptyView()
                    case .unavailable(let reason):
                        NativeCheckGapText.wait(reason, .init(locale: locale, hidden: hidden))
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
        func chooseCurrency(_ next: Currency?) {
            guard next != currency else { return }
            (amount, parts.fees, parts.interest) = drafts.change(
                from: currency, to: next, current: (amount, parts.fees, parts.interest), empty: ("", "", ""))
            currency = next
        }

        var currencies: [Currency] {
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
            guard let day = ledger.financialDay(referenceDate) else { return nil }
            do {
                return .init(value: try NativeBudgetInput(spaceID: ledger.spaceID, monthOf: day))
            } catch {
                NativeFailureLog.record("new budget month", error)
                return nil
            }
        }

        private var planID: UUID { plan?.id ?? newPlan }

        private var canSaveParts: Bool { plan.map { $0.costs.isEmpty && $0.stages.isEmpty } ?? true }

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
            let (bundle, locale) = (Bundle.veyrandiUI, locale)
            return .init(
                fees: String(localized: "Fees", bundle: bundle, locale: locale),
                interest: String(localized: "Interest", bundle: bundle, locale: locale),
                payment: { String(localized: "Payment \($0) of \($1)", bundle: bundle, locale: locale) })
        }
    }
#endif
