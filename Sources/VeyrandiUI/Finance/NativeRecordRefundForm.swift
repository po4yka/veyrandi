#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRecordRefundSheet: View {
        let purchase: LedgerEvent
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        private func remaining(in book: LedgerBook) -> Money? {
            do {
                return try NativePurchaseRefund.remaining(of: purchase, in: book)
            } catch {
                NativeFailureLog.record("refund remaining amount", error)
                return nil
            }
        }

        var body: some View {
            NavigationStack {
                if let book = ledger.book, let money = remaining(in: book) {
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
        @State private var purchases: [NativeRefundPurchaseInput] = []
        @State private var allowExcess = false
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
        @State private var chosen: [EntityID<ClassificationSplit>: EntityID<VeyrandiCore.Category>?] = [:]
        @FocusState private var focused: Field?

        init(purchase: LedgerEvent, remaining: Money, creditCurrency: Currency?, locale: Locale, today: Date) {
            self.purchase = purchase
            self.remaining = remaining
            self.creditCurrency = creditCurrency
            _amount = State(
                initialValue: remaining.isPositive
                    ? NativeOverviewInputText.number(remaining.amount, locale: locale) : "")
            _date = State(
                initialValue: NativeFinancialDay.display(purchase.dates.financialDate).map { max($0, today) }
                    ?? today)
        }

        private var money: Money? {
            LocalizedMoneyInput.money(amount, currency: remaining.currency, locale: locale)
        }
        private var creditedMoney: Money? {
            creditCurrency.flatMap { LocalizedMoneyInput.money(credited, currency: $0, locale: locale) }
        }
        private var shares: [NativePurchaseRefund.CategoryShare] {
            guard NativeRecordSplit.isSplit(purchase), let money, money.isPositive, let book = ledger.book else {
                return []
            }
            do {
                return try NativePurchaseRefund.shares(of: purchase, amount: money, in: book, categories: chosen)
            } catch {
                NativeFailureLog.record("refund category shares", error)
                return []
            }
        }

        var body: some View {
            LumenForm {
                NativeRecordCommitFailure(commit: commit) { save() }
                Section {
                    TextField(text: binding(.amount, $amount)) {
                        Text.shell("Amount").foregroundStyle(Lumen.secondaryInk)
                    }
                    .keyboardType(.decimalPad)
                    .focused($focused, equals: .amount)
                    .monospacedDigit()
                    .accessibilityIdentifier("native.record.linked.amount")
                    if creditCurrency != nil {
                        TextField(text: binding(.credited, $credited)) {
                            Text.shell("Credited to the account").foregroundStyle(Lumen.secondaryInk)
                        }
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
                if !hidden, let book = ledger.book {
                    NativeRefundAllocationsSection(
                        initial: purchase, book: book, currency: remaining.currency,
                        received: money, purchases: $purchases, allowExcess: $allowExcess)
                }
                if purchases.isEmpty, !shares.isEmpty { sharesSection }
            }
            .onChange(of: focused) { _, _ in typed.removeAll() }
            .onChange(of: hidden) { _, _ in
                focused = nil; typed.removeAll()
            }
            .navigationTitle(Text.shell("Record a refund"))
            .toolbarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(commit.locked)
            .onDisappear { Task { await commit.release(ledger: ledger) } }
            .toolbar { toolbar }
        }

        private func rateDifference(_ money: Money, credited: Money, in book: LedgerBook) -> Money? {
            do {
                return try NativePurchaseRefund.rateDifference(
                    of: purchase, amount: money, credited: credited, in: book)
            } catch {
                NativeFailureLog.record("refund rate difference", error)
                return nil
            }
        }

        @ViewBuilder private var footer: some View {
            if commit.rejected {
                Text.shell("Check the amounts assigned to the purchases and the refund date.")
            } else if let currency = creditCurrency {
                if !hidden, let money, let creditedMoney, let book = ledger.book,
                    let difference = rateDifference(money, credited: creditedMoney, in: book)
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
                ForEach(Array(shares.enumerated()), id: \.element.id) { index, share in
                    Picker(selection: categoryBinding(share)) {
                        Text.shell("Uncategorized").tag(EntityID<VeyrandiCore.Category>?.none)
                        ForEach(ledger.book?.catalog.activeCategories(for: .expense) ?? [], id: \.id) { value in
                            Text(verbatim: value.name).tag(Optional(value.id))
                        }
                    } label: {
                        Text(verbatim: shown(share.part.amount)).monospacedDigit()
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
    }

    extension NativeRecordRefundForm {
        private func shown(_ money: Money) -> String {
            hidden
                ? String(HeroFigure.parts(for: .hidden(money.currency), locale: locale).characters)
                : Localizer(locale: locale).money(money)
        }

        private func binding(_ field: Field, _ value: Binding<String>) -> Binding<String> {
            Binding(
                get: { !hidden || (focused == field && typed.contains(field)) ? value.wrappedValue : "" },
                set: { text in
                    guard !hidden || focused == field else { return }
                    typed.insert(field)
                    value.wrappedValue = text
                })
        }

        private func categoryBinding(_ share: NativePurchaseRefund.CategoryShare) -> Binding<
            EntityID<VeyrandiCore.Category>?
        > {
            Binding(get: { share.part.category?.id }, set: { chosen.updateValue($0, forKey: share.id) })
        }

        private func save() {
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
                        let allocations = try NativeRefundPurchaseInput.allocations(
                            purchases, primary: current, total: money, allowExcess: allowExcess, read: read.ledger,
                            locale: locale, day: day)
                        let parts =
                            try purchases.isEmpty && !chosen.isEmpty
                            ? NativePurchaseRefund.shares(
                                of: current, amount: money, in: read.ledger, categories: chosen
                            ).map(\.part)
                            : nil
                        return try NativePurchaseRefund.prepare(
                            of: current, amount: money, credited: credited, parts: parts,
                            on: day, read: read, stamp: (ledger.deviceID, instant), allocations: allocations)
                    })
            }
        }

        private func finish(_ accepted: Bool) { if accepted { dismiss() } }
    }
#endif
