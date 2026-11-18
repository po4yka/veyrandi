#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Currency level of an expense, an income or a refund, and for another currency its Rate level and the exact
    /// account amount. Preview and acceptance use the same conversion.
    struct NativeEntryConversionRows: View {
        let entry: NativeEntrySession
        let rates: [ExchangeRateBasis]
        let inputLocale: Locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var unit: AccountUnit? {
            entry.ledger.book?.units.first { $0.id == entry.draft?.source?.id }
        }

        private func moved(_ draft: NativeEntryDraft, foreign: Currency, basis: ExchangeRateBasis?) -> Money? {
            guard let basis,
                let amount = try? LocalizedMoneyInput.parse(draft.amountText, currency: foreign, locale: inputLocale)
            else { return nil }
            return try? MoneyCalculations.converted(amount, using: basis).money
        }

        var body: some View {
            if let draft = entry.draft, draft.kind != .transfer, let unit {
                NavigationLink {
                    NativeEntryCurrencyLevel(entry: entry, account: unit.currency)
                } label: {
                    LabeledContent {
                        Text(verbatim: (draft.foreignCurrency ?? unit.currency).code)
                    } label: {
                        Text.shell("Currency")
                    }
                }
                .accessibilityIdentifier("native.entry.currency")
                if let foreign = draft.foreignCurrency { conversion(draft, foreign: foreign, account: unit.currency) }
            }
        }

        @ViewBuilder private func conversion(
            _ draft: NativeEntryDraft, foreign: Currency, account: Currency
        ) -> some View {
            let basis = try? NativeEntryRate.basis(
                for: draft, source: foreign, destination: account, rates: rates, locale: inputLocale)
            NavigationLink {
                NativeEntryRateLevel(entry: entry, foreign: foreign, account: account, rates: rates)
            } label: {
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else if let basis {
                        Text(verbatim: "1 \(foreign.code) = \(basis.rate.inputText(inputLocale)) \(account.code)")
                            .monospacedDigit()
                    } else {
                        Text.shell("Enter a rate")
                    }
                } label: {
                    Text.shell("Rate")
                }
            }
            .accessibilityIdentifier("native.entry.rateLevel")
            if !hidden, let moved = moved(draft, foreign: foreign, basis: basis) {
                LabeledContent {
                    Text(verbatim: Localizer(locale: locale).money(moved)).monospacedDigit()
                } label: {
                    Text.shell("Account amount")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.entry.accountAmount")
            }
        }
    }

    private struct NativeEntryCurrencyLevel: View {
        let entry: NativeEntrySession
        let account: Currency
        @Environment(\.dismiss) private var dismiss
        @State private var search = ""
        @State private var converter = false

        private var selected: Currency { entry.draft?.foreignCurrency ?? account }
        private var codes: [String] {
            let common = [account.code] + ["EUR", "GEL", "RUB", "USD"].filter { $0 != account.code }
            let all = common + Currency.supportedCodes.filter { !common.contains($0) }
            let query = search.trimmingCharacters(in: .whitespaces)
            return query.isEmpty ? all : all.filter { $0.localizedCaseInsensitiveContains(query) }
        }

        var body: some View {
            List {
                Section {
                    ForEach(codes, id: \.self) { code in
                        Button {
                            choose(code)
                        } label: {
                            HStack {
                                Text(verbatim: code).foregroundStyle(Color.primary)
                                Spacer()
                                if code == selected.code {
                                    Image(systemName: "checkmark").accessibilityHidden(true)
                                }
                            }
                            .frame(minHeight: 44).contentShape(Rectangle())
                        }
                        .accessibilityAddTraits(code == selected.code ? .isSelected : [])
                        .accessibilityIdentifier("native.entry.currency.\(code)")
                    }
                }
                Section {
                    Button {
                        converter = true
                    } label: {
                        Text.shell("Open converter")
                    }
                    .accessibilityIdentifier("native.entry.openConverter")
                }
            }
            .navigationTitle(Text.shell("Currency"))
            .toolbarTitleDisplayMode(.inline)
            .searchable(text: $search, prompt: Text.shell("Search currencies"))
            .sheet(isPresented: $converter) { NativeConverterSheet(source: selected, target: account) }
        }

        private func choose(_ code: String) {
            guard let currency = try? Currency(code: code), let book = entry.ledger.book else { return }
            entry.updateInput { draft in
                if let value = try? draft.selectingCurrency(currency, in: book) { draft = value }
            }
            dismiss()
        }
    }

    private struct NativeEntryRateLevel: View {
        let entry: NativeEntrySession
        let foreign: Currency
        let account: Currency
        let rates: [ExchangeRateBasis]
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @FocusState private var focused: Bool
        /// Hidden mode shows a rate only while the person types it.
        @State private var typed = false

        private var inputLocale: Locale {
            .init(identifier: entry.draft?.inputLocaleIdentifier ?? locale.identifier)
        }
        private var saved: ExchangeRateBasis? {
            guard let date = entry.draft?.date else { return nil }
            return try? NativeEntryRate.savedRate(
                pair: .init(source: foreign, destination: account), on: date, rates: rates)
        }
        private var text: Binding<String> {
            Binding(
                get: { !hidden || typed ? entry.draft?.rateText ?? "" : "" },
                set: { value in
                    guard !hidden || focused else { return }
                    typed = true
                    entry.updateInput { $0.rateText = value }
                })
        }
        private var invalid: Bool {
            guard !hidden, let value = entry.draft?.rateText, !value.isEmpty else { return false }
            return (try? NativeEntryRateInput.parse(value, locale: inputLocale)) == nil
        }

        var body: some View {
            Form {
                Section {
                    LabeledContent {
                        TextField(text: text) { Text.shell("Rate") }
                            .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                            .focused($focused)
                            .accessibilityIdentifier("native.entry.rate")
                    } label: {
                        Text(verbatim: "\(account.code) / \(foreign.code)")
                    }
                } footer: {
                    if invalid {
                        Text.shell("Enter a rate above zero, using only digits and one decimal separator.")
                    } else if let saved, !hidden {
                        savedCaption(saved)
                    } else if saved == nil {
                        Text.shell("No saved rate for this date.")
                    }
                }
                if saved != nil, entry.draft?.rateText.isEmpty == false {
                    Section {
                        Button {
                            typed = false
                            entry.updateInput { $0.rateText = "" }
                        } label: {
                            Text.shell("Use the saved rate")
                        }
                        .accessibilityIdentifier("native.entry.useSavedRate")
                    }
                }
            }
            .navigationTitle(Text.shell("Rate"))
            .toolbarTitleDisplayMode(.inline)
            .onChange(of: focused) { _, _ in typed = false }
        }

        private func savedCaption(_ basis: ExchangeRateBasis) -> some View {
            HStack(spacing: 4) {
                Text(verbatim: "1 \(foreign.code) = \(basis.rate.inputText(inputLocale)) \(account.code) ·")
                Text(verbatim: basis.provenance.source)
                if let day = NativeFinancialDay.display(basis.provenance.date) {
                    Text(day, format: .dateTime.year().month().day())
                }
            }
        }
    }

    extension ExactDecimal {
        /// A rate as the rate field reads it: the field accepts only the decimal separator of the input locale.
        fileprivate func inputText(_ locale: Locale) -> String {
            canonicalString.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
        }
    }
#endif
