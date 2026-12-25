#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTransactionFilters: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Binding private var query: NativeTransactionQuery
        @State private var draft: NativeTransactionQuery
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var minimumText = ""
        @State private var maximumText = ""

        init(query: Binding<NativeTransactionQuery>) {
            _query = query
            _draft = State(initialValue: query.wrappedValue)
        }

        var body: some View {
            NavigationStack {
                filterForm
                    .onAppear {
                        minimumText = inputText(draft.minimumAmount)
                        maximumText = inputText(draft.maximumAmount)
                    }
                    .lumenSheetTitle("Filters")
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
                                apply()
                            } label: {
                                Text.shell("Apply")
                            }
                            .disabled(!validDates || !validAmounts).accessibilityIdentifier(
                                "native.transactions.applyFilters")
                        }
                    }
            }
        }

        private var filterForm: some View {
            LumenForm {
                if let book = ledger.book {
                    accountPicker(book)
                    purposePicker
                    categoryPicker(book)
                    currencyPicker(book)
                    tagPicker(book)
                    payeePicker(book)
                }
                Toggle(isOn: dated) { Text.shell("Date range") }
                if draft.start != nil {
                    DatePicker(selection: date(\.start), displayedComponents: .date) { Text.shell("Start date") }
                    DatePicker(selection: date(\.end), displayedComponents: .date) { Text.shell("End date") }
                }
                if !hidden, let currency = amountCurrency { amountFields(currency) }
                statePicker
                Button {
                    draft = NativeTransactionQuery(); draft.text = query.text
                    minimumText = ""; maximumText = ""
                } label: {
                    Text.shell("Clear filters")
                }
                .buttonStyle(.actionCapsule)
            }
        }

        private func accountPicker(_ book: LedgerBook) -> some View {
            LumenPicker(selection: $draft.account) {
                Text.shell("Any value").tag(nil as ScopedReference<AccountUnit>?)
                ForEach(book.units, id: \.id) { unit in
                    let name = book.accounts.first { $0.id == unit.account.id }?.name ?? unit.currency.code
                    Text(verbatim: "\(NativeNameMask.name(name, hidden: hidden)) · \(unit.currency.code)")
                        .tag(Optional(ScopedReference<AccountUnit>(spaceID: book.spaceID, id: unit.id)))
                }
            } label: {
                Text.shell("Account")
            }
        }

        private var purposePicker: some View {
            LumenPicker(selection: $draft.purpose) {
                Text.shell("Any value").tag(nil as ComponentPurpose?)
                ForEach(ComponentPurpose.allCases, id: \.self) { purpose in
                    Text.shell(LocalizedStringKey(purpose.nativeTitle)).tag(Optional(purpose))
                }
            } label: {
                Text.shell("Record type")
            }
        }

        private func categoryPicker(_ book: LedgerBook) -> some View {
            LumenPicker(selection: $draft.category) {
                Text.shell("Any value").tag(nil as ScopedReference<VeyrandiCore.Category>?)
                ForEach(book.catalog.categories, id: \.id) { category in
                    Text(verbatim: NativeNameMask.name(category.name, hidden: hidden))
                        .tag(Optional(ScopedReference<VeyrandiCore.Category>(spaceID: book.spaceID, id: category.id)))
                }
            } label: {
                Text.shell("Category")
            }
        }

        private func currencyPicker(_ book: LedgerBook) -> some View {
            LumenPicker(selection: $draft.currency) {
                Text.shell("Any value").tag(nil as Currency?)
                ForEach(Set(book.units.map(\.currency)).sorted { $0.code < $1.code }, id: \.self) { currency in
                    Text(verbatim: currency.code).tag(Optional(currency))
                }
            } label: {
                Text.shell("Currency")
            }
        }

        private var dated: Binding<Bool> {
            Binding(
                get: { draft.start != nil },
                set: { value in
                    draft.start = value ? ledger.financialDay(referenceDate) : nil
                    draft.end = draft.start
                })
        }

        private var validDates: Bool {
            guard let start = draft.start, let end = draft.end else { return true }
            return start <= end
        }

        private func date(_ path: WritableKeyPath<NativeTransactionQuery, FinancialDate?>) -> Binding<Date> {
            Binding(
                get: { draft[keyPath: path].flatMap(NativeFinancialDay.display) ?? ledger.now() },
                set: { value in
                    let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: value)
                    guard let year = parts.year, let month = parts.month, let day = parts.day else { return }
                    draft[keyPath: path] = FinancialDate.ifValid(year: year, month: month, day: day)
                })
        }
    }

    extension NativeTransactionFilters {
        fileprivate func tagPicker(_ book: LedgerBook) -> some View {
            LumenPicker(selection: $draft.tag) {
                Text.shell("Any value").tag(nil as ScopedReference<VeyrandiCore.Tag>?)
                let tags = book.catalog.tags.filter { $0.metadata.state.isActive || $0.id == draft.tag?.id }
                ForEach(tags, id: \.id) { tag in
                    Text(verbatim: NativeNameMask.name(tag.name, hidden: hidden))
                        .tag(Optional(ScopedReference<VeyrandiCore.Tag>(spaceID: book.spaceID, id: tag.id)))
                }
            } label: {
                Text.shell("Tag")
            }
            .accessibilityIdentifier("native.transactions.filter.tag")
        }

        fileprivate func payeePicker(_ book: LedgerBook) -> some View {
            let payees = book.catalog.counterparties.filter { $0.metadata.state.isActive || $0.id == draft.payee?.id }
            return LumenPicker(selection: $draft.payee) {
                Text.shell("Any value").tag(nil as ScopedReference<Counterparty>?)
                ForEach(payees, id: \.id) { payee in
                    Text(verbatim: NativeNameMask.name(payee.name, hidden: hidden))
                        .tag(Optional(ScopedReference<Counterparty>(spaceID: book.spaceID, id: payee.id)))
                }
            } label: {
                Text.shell("Payee")
            }
            .accessibilityIdentifier("native.transactions.filter.payee")
        }

        fileprivate var statePicker: some View {
            LumenPicker(selection: $draft.state) {
                Text.shell("Any value").tag(nil as NativeTransactionQuery.State?)
                ForEach(NativeTransactionQuery.State.allCases, id: \.self) { state in
                    if let book = ledger.book {
                        let text = NativeTransactionTokenText(
                            book: book, locale: locale, today: ledger.financialDay(referenceDate), hidden: hidden)
                        Text(verbatim: text.stateTitle(state)).tag(Optional(state))
                    }
                }
            } label: {
                Text.shell("State")
            }
            .accessibilityIdentifier("native.transactions.filter.state")
        }

        fileprivate var amountCurrency: Currency? {
            draft.currency ?? draft.minimumAmount?.currency ?? draft.maximumAmount?.currency
                ?? ledger.book?.units.first?.currency
        }

        fileprivate func amountFields(_ currency: Currency) -> some View {
            Section {
                TextField(text: $minimumText) { Text.shell("Minimum").foregroundStyle(Lumen.secondaryInk) }
                    .fieldKeyboard(.decimalPad)
                    .accessibilityIdentifier("native.transactions.filter.minimum")
                TextField(text: $maximumText) { Text.shell("Maximum").foregroundStyle(Lumen.secondaryInk) }
                    .fieldKeyboard(.decimalPad)
                    .accessibilityIdentifier("native.transactions.filter.maximum")
            } header: {
                Text(verbatim: Localizer(locale: locale)("Amount") + " · " + currency.code)
            } footer: {
                if !validAmounts {
                    Text.shell("Enter a valid amount range.")
                        .accessibilityIdentifier("native.transactions.filter.amountError")
                }
            }
        }

        fileprivate func inputText(_ money: Money?) -> String {
            money?.amount.decimalValue.formatted(.number.locale(locale).grouping(.never)) ?? ""
        }

        fileprivate func bound(_ text: String) -> Money? {
            let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !value.isEmpty, let amountCurrency,
                let money = LocalizedMoneyInput.money(value, currency: amountCurrency, locale: locale),
                !money.isNegative
            else { return nil }
            return money
        }

        fileprivate var validAmounts: Bool {
            if hidden { return true }
            let minimum = bound(minimumText)
            let maximum = bound(maximumText)
            let blank = { (text: String) in text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            guard minimum != nil || blank(minimumText), maximum != nil || blank(maximumText) else { return false }
            if let minimum, let maximum { return minimum.amount <= maximum.amount }
            return true
        }

        fileprivate func apply() {
            if !hidden {
                draft.minimumAmount = bound(minimumText)
                draft.maximumAmount = bound(maximumText)
            }
            query = draft
            dismiss()
        }
    }
#endif
