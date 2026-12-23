#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCommitmentForm: View {
        let session: NativePurchaseSession
        let original: NativeSpendingCommitment?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var isCap = true
        @State private var amount = ""
        @State private var currency: Currency?
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State private var period = NativeCapPeriod.weekly
        @State private var days = 14
        @State private var failed = false

        @State private var initial: Fields?

        private struct Fields: Equatable {
            let isCap: Bool
            let amount: String
            let currency: Currency?
            let category: EntityID<VeyrandiCore.Category>?
            let period: NativeCapPeriod
            let days: Int
        }

        private var fields: Fields {
            .init(isCap: isCap, amount: amount, currency: currency, category: category, period: period, days: days)
        }

        private var edited: Bool { initial.map { $0 != fields } ?? false }

        var body: some View {
            NavigationStack {
                LumenForm {
                    if hidden {
                        NativeShowAmountsButton(identifier: "native.purchases.commitment.showAmounts")
                    } else {
                        ruleSection
                        changeSection
                        if failed { Text.shell("Check the amount, the currency, and the category.") }
                    }
                }
                .navigationTitle(Text.shell(original == nil ? "Add spending rule" : "Change spending rule"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        NativePurchaseCancel(edited: edited, saving: session.isSaving)
                            .accessibilityIdentifier("native.purchases.commitment.cancel")
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { await save() }
                        } label: {
                            Text.shell("Save")
                        }
                        .disabled(hidden || rule == nil || session.isSaving)
                        .accessibilityIdentifier("native.purchases.commitment.save")
                    }
                }
                .onAppear(perform: fill)
            }
            .interactiveDismissDisabled(edited || session.isSaving)
        }

        @ViewBuilder private var ruleSection: some View {
            Section {
                Picker(selection: $isCap) {
                    Text.shell("Category cap").tag(true)
                    Text.shell("Wait before buying").tag(false)
                } label: {
                    Text.shell("Spending rule")
                }
                .disabled(original != nil)
                .accessibilityIdentifier("native.purchases.commitment.kind")
                TextField(text: $amount) {
                    Text.shell(isCap ? "Cap" : "From amount").foregroundStyle(Lumen.secondaryInk)
                }
                .keyboardType(.decimalPad)
                .accessibilityIdentifier("native.purchases.commitment.amount")
                Picker(selection: $currency) {
                    ForEach(currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
                } label: {
                    Text.shell("Currency")
                }
                if isCap {
                    Picker(selection: $category) {
                        Text.shell("Choose a category").tag(EntityID<VeyrandiCore.Category>?.none)
                        ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                            Text(verbatim: $0.name).tag(Optional($0.id))
                        }
                    } label: {
                        Text.shell("Category")
                    }
                    .accessibilityIdentifier("native.purchases.commitment.category")
                    Picker(selection: $period) {
                        Text.shell("Every week").tag(NativeCapPeriod.weekly)
                        Text.shell("Every month").tag(NativeCapPeriod.monthly)
                    } label: {
                        Text.shell("Period")
                    }
                } else {
                    Stepper(value: $days, in: NativeCommitmentRule.waitDaysRange) {
                        Text.shell("Wait \(days) days")
                    }
                    .accessibilityIdentifier("native.purchases.commitment.days")
                }
            } footer: {
                timing
            }
        }

        @ViewBuilder private var changeSection: some View {
            if let original {
                Section {
                    Button {
                        Task { await apply(rule: original.rule, paused: true) }
                    } label: {
                        Text.shell("Pause")
                    }
                    Button(role: .destructive) {
                        Task { await apply(rule: nil, paused: false) }
                    } label: {
                        Text.shell("Delete spending rule")
                    }
                } footer: {
                    Text.shell("A pause or a delete applies after 48 hours.")
                }
            }
        }

        private var currencies: [Currency] {
            var seen: Set<String> = []
            return (ledger.book?.units ?? []).filter { $0.metadata.state.isActive }.map(\.currency)
                .filter { seen.insert($0.code).inserted }
        }

        private var rule: NativeCommitmentRule? {
            guard let currency, let money = LocalizedMoneyInput.money(amount, currency: currency, locale: locale),
                money.amount > .zero
            else { return nil }
            if !isCap { return .waitAtOrAbove(money, days: days) }
            guard let category else { return nil }
            return .cap(category: category, period: period, limit: money)
        }

        @ViewBuilder private var timing: some View {
            if let original, let rule, original.rule.isLooser(rule) {
                Text.shell("This change is less strict, so it applies after 48 hours.")
            } else if original != nil {
                Text.shell("This change is stricter, so it applies at once.")
            }
        }

        private func fill() {
            guard initial == nil else { return }
            defer { initial = fields }
            currency = currency ?? currencies.first
            guard let original else { return }
            switch original.rule {
            case .waitAtOrAbove(let money, let waitDays):
                isCap = false; currency = money.currency; days = waitDays
                amount = LocalizedMoneyInput.text(money, locale: locale)
            case .cap(let id, let value, let limit):
                isCap = true; category = id; period = value; currency = limit.currency
                amount = LocalizedMoneyInput.text(limit, locale: locale)
            }
        }

        private func save() async {
            guard let rule else { failed = true; return }
            await apply(rule: rule, paused: false)
        }

        private func apply(rule: NativeCommitmentRule?, paused: Bool) async {
            let now = ledger.now()
            let saved = await session.update { book in
                if let original {
                    book.change(original.id, to: rule, paused: paused, at: now)
                } else if let rule {
                    book.commitments.append(.init(rule: rule))
                }
            }
            if saved { dismiss() } else { failed = true }
        }
    }

#endif
