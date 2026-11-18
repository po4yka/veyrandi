#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Record a refund from the record page. The expense stays as it was. Owner decisions 2026-11-08: a foreign
    /// purchase takes the amount that the bank credited, and the refund of a split purchase has the purchase shares,
    /// with a category that the person can change on each share.
    struct NativeRecordRefundSheet: View {
        let purchase: LedgerEvent
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            NavigationStack {
                if let book = ledger.book, let money = try? NativePurchaseRefund.remaining(of: purchase, in: book) {
                    NativeRecordRefundForm(
                        purchase: purchase, remaining: money,
                        creditCurrency: NativePurchaseRefund.creditCurrency(of: purchase, in: book), locale: locale,
                        today: NativeFinancialDay.instant(referenceDate))
                }
            }
        }
    }

    private struct NativeRecordRefundForm: View {
        private enum Field: Hashable { case amount, credited }

        let purchase: LedgerEvent
        let remaining: Money
        let creditCurrency: Currency?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var commit = NativeRecordCommit()
        @State private var amount: String
        @State private var credited = ""
        @State private var typed: Set<Field> = []
        @State private var date: Date
        /// Categories that the person chose for a share, by share position.
        @State private var chosen: [Int: EntityID<VeyrandiCore.Category>?] = [:]
        @FocusState private var focused: Field?

        /// `locale` is the locale that the form parses with, so the first amount reads back as written.
        init(purchase: LedgerEvent, remaining: Money, creditCurrency: Currency?, locale: Locale, today: Date) {
            self.purchase = purchase
            self.remaining = remaining
            self.creditCurrency = creditCurrency
            _amount = State(initialValue: NativeOverviewInputText.number(remaining.amount, locale: locale))
            _date = State(
                initialValue: NativeFinancialDay.display(purchase.dates.financialDate).map { max($0, today) }
                    ?? today)
        }

        private var money: Money? {
            try? LocalizedMoneyInput.parse(amount, currency: remaining.currency, locale: locale)
        }
        private var creditedMoney: Money? {
            creditCurrency.flatMap { try? LocalizedMoneyInput.parse(credited, currency: $0, locale: locale) }
        }
        private var shares: [NativeRecordSplitPart] {
            guard NativeRecordSplit.isSplit(purchase), let money, money.isPositive,
                let shares = try? NativePurchaseRefund.shares(of: purchase, amount: money)
            else { return [] }
            return shares.enumerated().map { index, share in
                guard let choice = chosen[index] else { return share }
                return .init(amount: share.amount, category: choice.map { .init(spaceID: ledger.spaceID, id: $0) })
            }
        }

        var body: some View {
            Form {
                // Retry reads the form again, so an edit after a failed save is not replaced by the older input.
                NativeRecordCommitFailure(commit: commit) { save() }
                Section {
                    TextField(text: binding(.amount, $amount)) { Text.shell("Amount") }
                        .keyboardType(.decimalPad)
                        .focused($focused, equals: .amount)
                        .monospacedDigit()
                        .accessibilityIdentifier("native.record.linked.amount")
                    if creditCurrency != nil {
                        TextField(text: binding(.credited, $credited)) { Text.shell("Credited to the account") }
                            .keyboardType(.decimalPad)
                            .focused($focused, equals: .credited)
                            .monospacedDigit()
                            .accessibilityIdentifier("native.record.refund.credited")
                    }
                    DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Date") }
                        .accessibilityIdentifier("native.record.linked.date")
                } footer: {
                    footer
                }
                if !shares.isEmpty { sharesSection }
            }
            .onChange(of: focused) { _, _ in typed.removeAll() }
            .onChange(of: hidden) { _, _ in
                focused = nil; typed.removeAll()
            }
            .navigationTitle(Text.shell("Record a refund"))
            .toolbarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(commit.locked)
            // A refused save leaves no kept review after the form closes.
            .onDisappear { Task { await commit.release(ledger: ledger) } }
            .toolbar { toolbar }
        }

        @ViewBuilder private var footer: some View {
            if commit.rejected {
                Text.shell("Use an amount up to the purchase and a date on or after it.")
            } else if let currency = creditCurrency {
                if !hidden, let money, let creditedMoney, let book = ledger.book,
                    let difference = try? NativePurchaseRefund.rateDifference(
                        of: purchase, amount: money, credited: creditedMoney, in: book)
                {
                    let value = Localizer(locale: locale).money(difference)
                    Group {
                        if difference.isNegative {
                            Text.shell("Loss from the rate: \(value). It stays on the purchase.")
                        } else if difference.isZero {
                            Text.shell("The bank credited the purchase rate.")
                        } else {
                            Text.shell("Gain from the rate: \(value). It stays on the purchase.")
                        }
                    }
                    .accessibilityIdentifier("native.record.refund.rateDifference")
                } else {
                    Text.shell("Enter the amount in \(currency.code) that the bank credited.")
                }
            }
        }

        private var sharesSection: some View {
            Section {
                ForEach(Array(shares.enumerated()), id: \.offset) { index, share in
                    Picker(selection: categoryBinding(index, share)) {
                        Text.shell("Uncategorized").tag(EntityID<VeyrandiCore.Category>?.none)
                        ForEach(ledger.book?.catalog.activeCategories(for: .expense) ?? [], id: \.id) { value in
                            Text(verbatim: value.name).tag(Optional(value.id))
                        }
                    } label: {
                        Text(verbatim: shown(share.amount)).monospacedDigit()
                    }
                    .accessibilityLabel(Text.shell("Category, share \(index + 1)"))
                    .accessibilityIdentifier("native.record.refund.share.\(index)")
                }
            } header: {
                Text.shell("Categories")
            } footer: {
                Text.shell("The refund has the same shares as the purchase.")
            }
        }

        @ToolbarContentBuilder private var toolbar: some ToolbarContent {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    dismiss()
                } label: {
                    Text.shell("Cancel")
                }
                .disabled(commit.locked)
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    save()
                } label: {
                    Text.shell("Save")
                }
                .disabled(commit.locked)
                .accessibilityIdentifier("native.record.linked.save")
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button {
                    focused = nil
                } label: {
                    Text.shell("Done")
                }
            }
        }

        /// The amount, or the masked amount while amounts are hidden.
        private func shown(_ money: Money) -> String {
            hidden
                ? String(HeroFigure.parts(for: .hidden(money.currency), locale: locale).characters)
                : Localizer(locale: locale).money(money)
        }

        /// While amounts are hidden, a field shows only what the person types into it while it has focus.
        private func binding(_ field: Field, _ value: Binding<String>) -> Binding<String> {
            Binding(
                get: { !hidden || (focused == field && typed.contains(field)) ? value.wrappedValue : "" },
                set: { text in
                    guard !hidden || focused == field else { return }
                    typed.insert(field)
                    value.wrappedValue = text
                })
        }

        private func categoryBinding(
            _ index: Int, _ share: NativeRecordSplitPart
        ) -> Binding<EntityID<VeyrandiCore.Category>?> {
            Binding(get: { share.category?.id }, set: { chosen[index] = $0 })
        }

        private func save() {
            let parts = shares
            Task {
                await finish(
                    commit.submit(ledger: ledger) { read, instant, _ in
                        guard let day = NativeFinancialDay.from(date) else {
                            throw DomainValidationError.invalidValue("record date")
                        }
                        guard let current = read.ledger.events.first(where: { $0.id == purchase.id }) else {
                            throw DomainValidationError.conflict
                        }
                        let money = try LocalizedMoneyInput.parse(amount, currency: remaining.currency, locale: locale)
                        let credited = try creditCurrency.map {
                            try LocalizedMoneyInput.parse(credited, currency: $0, locale: locale)
                        }
                        return try NativePurchaseRefund.prepare(
                            of: current, amount: money, credited: credited, parts: parts.isEmpty ? nil : parts,
                            on: day, read: read, stamp: (ledger.deviceID, instant))
                    })
            }
        }

        private func finish(_ accepted: Bool) { if accepted { dismiss() } }
    }
#endif
