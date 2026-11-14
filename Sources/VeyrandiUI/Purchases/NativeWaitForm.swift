#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Starts a wait. The tier comes from the price and the commitments, and it is fixed at the start.
    struct NativeWaitForm: View {
        let session: NativePurchaseSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession
        @State private var name = ""
        @State private var amount = ""
        @State private var currency: Currency?
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State private var payee = ""
        @State private var desire = 0
        @State private var note = ""
        @State private var reasons: Set<NativeWaitReason> = []
        @State private var failed = false
        @State private var rateEditor: NativeManualRateEditorSelection?
        /// One wait for each open form, so a retry after a failed save writes the same plan and wait.
        @State private var id = UUID()
        @State private var plan = UUID()

        var body: some View {
            NavigationStack {
                Form {
                    itemSection
                    noteSection
                    if let rate = tier?.missingRate {
                        Section {
                            NativeAddRateButton(rate: rate) { rateEditor = .init(previous: nil, missing: $0) }
                        }
                    }
                    if failed { Text.shell("Check the item and the price.") }
                }
                .navigationTitle(Text.shell("Add to waiting list"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { await save() }
                        } label: {
                            Text.shell("Start wait")
                        }
                        .disabled(days == 0 || session.isSaving)
                        .accessibilityHint(days == 0 ? tierText : Text(verbatim: ""))
                        .accessibilityIdentifier("native.purchases.wait.save")
                    }
                }
                .onAppear { currency = currency ?? currencies.first }
            }
            .interactiveDismissDisabled()
            .sheet(item: $rateEditor) { selection in
                if let currencySession {
                    NativeCurrencyRateEditor(session: currencySession, selection: selection, inputLocale: locale)
                }
            }
        }

        @ViewBuilder private var itemSection: some View {
            Section {
                TextField(text: $name) { Text.shell("Item") }
                    .accessibilityIdentifier("native.purchases.wait.name")
                TextField(text: $amount) { Text.shell("Price") }
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("native.purchases.wait.price")
                Picker(selection: $currency) {
                    ForEach(currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityIdentifier("native.purchases.wait.currency")
                Picker(selection: $category) {
                    Text.shell("None").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                        Text(verbatim: $0.name).tag(Optional($0.id))
                    }
                } label: {
                    Text.shell("Category")
                }
                TextField(text: $payee) { Text.shell("Shop") }
            }
        }

        @ViewBuilder private var noteSection: some View {
            Section {
                Picker(selection: $desire) {
                    Text.shell("Not rated").tag(0)
                    ForEach(1...5, id: \.self) { Text(verbatim: String($0)).tag($0) }
                } label: {
                    Text.shell("How much do you want it?")
                }
                NativeWaitReasonChips(selection: $reasons)
                TextField(text: $note, axis: .vertical) { Text.shell("Note") }
            } footer: {
                tierText
            }
        }

        private var currencies: [Currency] {
            var seen: Set<String> = []
            return (ledger.book?.units ?? []).filter { $0.metadata.state.isActive }.map(\.currency)
                .filter { seen.insert($0.code).inserted }
        }

        private var price: Money? {
            guard let currency else { return nil }
            return try? LocalizedMoneyInput.parse(amount, currency: currency, locale: locale)
        }

        private var tier: NativeCheckLine<Int>? {
            guard let price, !price.isNegative, !price.isZero, let read = ledger.financialRead,
                let today = NativeFinancialDay.current(referenceDate),
                let rates = try? NativeRatesToday.forPurchase(
                    price: price, read: read, rates: currencySession?.value?.activeRates,
                    reportingCurrency: currencySession?.value?.reportingCurrency, today: today)
            else { return nil }
            return try? NativeCommitments.waitDays(
                for: price, commitments: session.book.commitments, tiers: session.book.settings.waitTiers, rates: rates,
                at: Date())
        }

        /// The days of the wait; zero offers no wait.
        private var days: Int {
            guard case .value(let days) = tier else { return 0 }
            return days
        }

        private var tierText: Text {
            switch tier {
            case nil: Text.shell("Enter the price to see the wait.")
            case .unavailable(let reason)?: NativeCheckGapText.wait(reason, .init(locale: locale, hidden: false))
            case .value(0)?: Text.shell("No wait is needed at this price.")
            case .value(let days)?: Text.shell("Wait \(days) days. The end stays fixed if the price changes later.")
            }
        }

        private func save() async {
            let days = days
            guard let price, days > 0 else { failed = true; return }
            guard
                var wait = try? NativePurchaseWait(
                    id: id, plan: plan, name: name, price: price, category: category, payee: payee, startedAt: Date(),
                    tierDays: days, timeZoneIdentifier: TimeZone.current.identifier,
                    desireAtStart: desire == 0 ? nil : desire, note: note)
            else {
                failed = true
                return
            }
            wait.reasons = reasons
            guard await session.save(wait, life: life, ledger: ledger, referenceDate: referenceDate)
            else {
                failed = true
                return
            }
            dismiss()
        }
    }
#endif
