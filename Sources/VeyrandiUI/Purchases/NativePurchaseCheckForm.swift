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
        @State private var name = ""
        @State private var amount = ""
        @State private var currency: Currency?
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State private var repeats: NativeRepeat?
        @State private var inParts = false
        @State private var parts = NativePartsFields()
        @State private var failed = false

        var body: some View {
            NavigationStack {
                Form {
                    inputSection
                    NativePartsSection(enabled: $inParts, fields: $parts)
                    if let check { NativePurchaseCheckLines(check: check) }
                    decisions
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
                Picker(selection: $category) {
                    Text.shell("None").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                        Text(verbatim: $0.name).tag(Optional($0.id))
                    }
                } label: {
                    Text.shell("Category")
                }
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

        @ViewBuilder private var decisions: some View {
            if let check {
                Section {
                    HStack(spacing: 12) {
                        decision("Buy now") { await decide(check, outcome: .bought(event: nil), days: 0) }
                        if check.waitDays > 0 {
                            decision("Wait \(check.waitDays) days") {
                                await decide(check, outcome: nil, days: check.waitDays)
                            }
                        }
                        decision("Skip") { await decide(check, outcome: .skipped, days: 0) }
                    }
                } footer: {
                    if check.waitDays == 0 { Text.shell("No wait is needed at this price.") }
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
            let input = NativePurchaseCheckInput(price: price, category: category, repeats: repeats, parts: terms)
            return try? NativePurchaseChecks.evaluate(
                input, read: read, book: session.book, today: today, commitments: Date())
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
