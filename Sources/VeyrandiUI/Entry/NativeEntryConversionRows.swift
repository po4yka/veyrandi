#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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
                let amount = LocalizedMoneyInput.money(draft.amountText, currency: foreign, locale: inputLocale)
            else { return nil }
            do {
                return try MoneyCalculations.converted(amount, using: basis).money
            } catch {
                NativeFailureLog.record("entry converted amount", error)
                return nil
            }
        }

        var body: some View {
            if let draft = entry.draft, draft.kind != .transfer, let unit {
                NavigationLink {
                    NativeEntryCurrencyLevel(entry: entry, account: unit.currency)
                } label: {
                    LabeledContent {
                        Text(verbatim: (draft.foreignCurrency ?? unit.currency).code).foregroundStyle(
                            Lumen.secondaryInk)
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
            let basis = NativeEntryRateReading.basis(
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
                    Text(verbatim: Localizer(locale: locale).money(moved)).monospacedDigit().foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Account amount")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.entry.accountAmount")
            }
        }
    }

    private enum NativeEntryRateReading {
        static func basis(
            for draft: NativeEntryDraft, source: Currency, destination: Currency, rates: [ExchangeRateBasis],
            locale: Locale
        ) -> ExchangeRateBasis? {
            do {
                return try NativeEntryRate.basis(
                    for: draft, source: source, destination: destination, rates: rates, locale: locale)
            } catch is DomainValidationError {
                return nil
            } catch {
                NativeFailureLog.record("entry rate basis", error)
                return nil
            }
        }

        static func saved(
            pair: CurrencyPair, on date: FinancialDate, rates: [ExchangeRateBasis]
        ) -> ExchangeRateBasis? {
            do {
                return try NativeEntryRate.savedRate(pair: pair, on: date, rates: rates)
            } catch {
                NativeFailureLog.record("entry saved rate", error)
                return nil
            }
        }

        static func isValid(_ text: String, locale: Locale) -> Bool {
            do {
                _ = try NativeEntryRateInput.parse(text, locale: locale)
                return true
            } catch {
                return false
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
            LumenList {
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
            guard let currency = Currency(isoCode: code), let book = entry.ledger.book else { return }
            entry.updateInput { draft in
                do {
                    draft = try draft.selectingCurrency(currency, in: book)
                } catch {
                    NativeFailureLog.record("entry currency selection", error)
                }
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
        @State private var typed = false

        private var inputLocale: Locale {
            .init(identifier: entry.draft?.inputLocaleIdentifier ?? locale.identifier)
        }
        private var saved: ExchangeRateBasis? {
            guard let date = entry.draft?.date else { return nil }
            return NativeEntryRateReading.saved(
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
            return !NativeEntryRateReading.isValid(value, locale: inputLocale)
        }

        var body: some View {
            LumenForm {
                Section {
                    LabeledContent {
                        TextField(text: text) { Text.shell("Rate").foregroundStyle(Lumen.secondaryInk) }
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
        fileprivate func inputText(_ locale: Locale) -> String {
            canonicalString.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
        }
    }
#endif
