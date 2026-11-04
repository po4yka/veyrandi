#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Check a purchase (F-260, F-269). The check is read-only; only Buy now, Wait, or Skip writes a record.
    struct NativePurchaseCheckForm: View {
        let session: NativePurchaseSession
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
                .onAppear { currency = currency ?? currencies.first }
            }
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

        private func decide(_ check: NativePurchaseCheck, outcome: NativeWaitOutcome?, days: Int) async {
            let now = Date()
            let saved = await session.update { book in
                var wait = try NativePurchaseWait(
                    name: name, price: check.price, category: category, startedAt: now, tierDays: days,
                    timeZoneIdentifier: TimeZone.current.identifier)
                wait.parts = terms
                if let outcome { try wait.decide(outcome, desire: nil, at: now) }
                book.waits.append(wait)
            }
            if saved { dismiss() } else { failed = true }
        }
    }
#endif
