#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeEntryConversionRows: View {
        let entry: NativeEntrySession
        let rates: [ExchangeRateBasis]
        let inputLocale: Locale
        let chooseRate: () -> Void
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var unit: AccountUnit? {
            entry.book?.units.first { $0.id == entry.draft?.source?.id }
        }

        private func moved(_ draft: NativeEntryDraft, foreign: Currency, basis: ExchangeRateBasis?) -> Money? {
            guard let basis,
                let amount = LocalizedMoneyInput.money(draft.amountText, currency: foreign, locale: inputLocale)
            else { return nil }
            return MoneyCalculations.convertedMoneyIfAvailable(amount, using: basis)
        }

        var body: some View {
            if let draft = entry.draft, draft.kind != .transfer, let unit {
                if let foreign = draft.foreignCurrency { conversion(draft, foreign: foreign, account: unit.currency) }
            }
        }

        @ViewBuilder private func conversion(
            _ draft: NativeEntryDraft, foreign: Currency, account: Currency
        ) -> some View {
            let basis = NativeEntryRate.basisIfAvailable(
                for: draft, source: foreign, destination: account, rates: rates, locale: inputLocale)
            NativeEntryPageRow(open: chooseRate) {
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

    struct NativeEntryTransferRate: View {
        let basis: ExchangeRateBasis
        let sent: Money
        let received: Money
        @Environment(\.locale) private var locale

        var body: some View {
            let rate = NativeEntryRate.shortRate(basis.rate, sent: sent, received: received)
            let number = rate.rate.inputText(locale)
            let sign = rate.exact ? "=" : "≈"
            LabeledContent {
                Text(verbatim: "1 \(basis.pair.source.code) \(sign)\u{00A0}\(number) \(basis.pair.destination.code)")
                    .monospacedDigit().foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell("Rate")
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.entry.transferRate")
        }
    }

    struct NativeEntryCurrencyLevel: View {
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
            return query.isEmpty ? all : all.filter { $0.containsInSearch(query) }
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
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.entry.openConverter")
                }
            }
            .navigationTitle(Text.shell("Currency"))
            .toolbarTitleDisplayMode(.inline)
            .searchable(text: $search, prompt: Text.shell("Search currencies"))
            .sheet(isPresented: $converter) { NativeConverterSheet(source: selected, target: account) }
        }

        private func choose(_ code: String) {
            guard let currency = Currency(supportedCode: code), let book = entry.book else { return }
            entry.updateInput { draft in
                if let value = draft.selectingCurrencyIfAvailable(currency, in: book) { draft = value }
            }
            dismiss()
        }
    }

    struct NativeEntryRateLevel: View {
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
            return NativeEntryRate.savedRateIfAvailable(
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
            return (NativeEntryRateInput.value(value, locale: inputLocale)) == nil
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
                        .buttonStyle(.actionCapsule)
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
