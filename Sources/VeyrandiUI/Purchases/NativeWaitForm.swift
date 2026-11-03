#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Starts a wait. The tier comes from the price and the commitments, and it is fixed at the start.
    struct NativeWaitForm: View {
        let session: NativePurchaseSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @State private var name = ""
        @State private var amount = ""
        @State private var currency: Currency?
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State private var payee = ""
        @State private var desire = 0
        @State private var note = ""
        @State private var failed = false

        var body: some View {
            NavigationStack {
                Form {
                    itemSection
                    noteSection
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
                        .disabled((tier ?? 0) == 0 || session.isSaving)
                        .accessibilityIdentifier("native.purchases.wait.save")
                    }
                }
                .onAppear { currency = currency ?? currencies.first }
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

        private var tier: Int? {
            guard let price, !price.isNegative, !price.isZero else { return nil }
            let required = NativeCommitments.requiredWait(for: price, commitments: session.book.commitments, at: Date())
            return NativeWaitTiers.days(for: price, required: required)
        }

        private var tierText: Text {
            switch tier {
            case nil: Text.shell("Enter the price to see the wait.")
            case 0: Text.shell("No wait is needed at this price.")
            case let days?: Text.shell("Wait \(days) days. The end stays fixed if the price changes later.")
            }
        }

        private func save() async {
            guard let price, let tier, tier > 0 else { failed = true; return }
            let saved = await session.update { book in
                book.waits.append(
                    try NativePurchaseWait(
                        name: name, price: price, category: category, payee: payee, startedAt: Date(),
                        tierDays: tier, timeZoneIdentifier: TimeZone.current.identifier,
                        desireAtStart: desire == 0 ? nil : desire, note: note))
            }
            if saved { dismiss() } else { failed = true }
        }
    }
#endif
