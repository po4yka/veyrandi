#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeConverterSheet: View {
        @Environment(\.nativeCurrencySession) private var session
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(\.accessibilityReduceMotion) private var reduced
        @State private var amount = ""
        @State private var source: String?
        @State private var target: String?
        @State private var enteredRate = ""
        @State private var replacement = NativeRetainedNameInput()
        @State private var rateCleared = false
        @FocusState private var focus: Field?
        private enum Field { case amount, rate }

        init(source: Currency? = nil, target: Currency? = nil) {
            let destination = target?.code ?? (source?.code == "USD" ? "EUR" : "USD")
            let other = destination == "EUR" ? "USD" : "EUR"
            _source = State(initialValue: source?.code == destination ? other : source?.code ?? other)
            _target = State(initialValue: destination)
        }

        var body: some View {
            NavigationStack {
                LumenForm {
                    currencies
                    result
                    lifeTimeLine
                    rateSection
                }
                .navigationTitle(Text.shell("Currency converter"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                    }
                }
                .onChange(of: focus) { replacement.reset() }
                .onChange(of: hidden) {
                    focus = nil; replacement.reset()
                }
                .accessibilityIdentifier("native.converter")
                .task { if session?.hasLoaded == false { await session?.load() } }
            }
        }

        private func clearManualRate() {
            guard !enteredRate.isEmpty else { return }
            enteredRate = ""
            rateCleared = true
        }

        private var currencies: some View {
            Section {
                TextField(text: input($amount, field: .amount)) {
                    Text.shell("Amount").foregroundStyle(Lumen.secondaryInk)
                }
                .fieldKeyboard(.numbersAndPunctuation).focused($focus, equals: .amount)
                .accessibilityIdentifier("native.converter.amount")
                currencyPicker("From currency", selection: $source, identifier: "native.converter.from")
                currencyPicker("To currency", selection: $target, identifier: "native.converter.to")
                Button {
                    focus = nil
                    clearManualRate()
                    withAnimation(reduced || hidden ? nil : Motion.fade) {
                        swap(&source, &target)
                    }
                } label: {
                    HStack {
                        Text.shell("Swap currencies")
                        Spacer()
                        if !hidden, let source, let target {
                            NativeEntryTransferThread(from: source, to: target)
                                .contentTransition(.opacity)
                        }
                    }
                }
                .accessibilityIdentifier("native.converter.swap")
            }
        }

        private func input(_ value: Binding<String>, field: Field) -> Binding<String> {
            Binding(
                get: { replacement.text(value.wrappedValue, hidden: hidden, focused: focus == field) },
                set: { text in
                    if let next = replacement.replace(text, hidden: hidden, focused: focus == field) {
                        value.wrappedValue = next
                    }
                })
        }

        private var rateSection: some View {
            Section {
                TextField(text: input($enteredRate, field: .rate)) {
                    Text.shell("Rate for this calculation").foregroundStyle(Lumen.secondaryInk)
                }
                .fieldKeyboard(.numbersAndPunctuation).focused($focus, equals: .rate)
                .onChange(of: enteredRate) { if !enteredRate.isEmpty { rateCleared = false } }
                .accessibilityIdentifier("native.converter.rate")
            } footer: {
                if rateCleared { Text.shell("Currency pair changed. The manual rate was cleared.") }
                Text.shell("Leave it empty to use the saved rates. An estimate adds no record.")
            }
        }

        private func currencyPicker(
            _ title: LocalizedStringKey, selection: Binding<String?>, identifier: String
        ) -> some View {
            let pair = Binding(
                get: { selection.wrappedValue },
                set: { code in
                    guard selection.wrappedValue != code else { return }
                    clearManualRate()
                    selection.wrappedValue = code
                })
            return Picker(selection: pair) {
                NativeCurrencyOptions(
                    identifier: identifier, excluding: selection.wrappedValue == source ? target : source)
            } label: {
                Text.shell(title)
            }
            .pickerStyle(.navigationLink)
            .accessibilityIdentifier(identifier)
        }

        private enum Outcome {
            case empty, invalidAmount, invalidRate, unavailable
            case ratesLoading, ratesUnreadable
            case value(NativeConversion)
        }

        private var outcome: Outcome {
            guard !amount.trimmingCharacters(in: .whitespaces).isEmpty else { return .empty }
            guard let source, let target, source != target, let from = Currency(supportedCode: source),
                let targetCurrency = Currency(supportedCode: target),
                let money = LocalizedMoneyInput.money(amount, currency: from, locale: locale)
            else { return .invalidAmount }
            if !enteredRate.trimmingCharacters(in: .whitespaces).isEmpty {
                guard let rate = NativeEntryRateInput.value(enteredRate, locale: locale),
                    let value = NativeCurrencyConverter.conversionIfAvailable(
                        money, to: targetCurrency, enteredRate: rate)
                else { return .invalidRate }
                return .value(value)
            }
            guard let rates = session?.value?.activeRates else {
                return session?.isLoading == true ? .ratesLoading : .ratesUnreadable
            }
            guard let today = ledger?.financialDay(referenceDate),
                let value = NativeCurrencyConverter.conversionIfAvailable(
                    money, to: targetCurrency, rates: rates, today: today)
            else { return .unavailable }
            return .value(value)
        }

        @ViewBuilder private var lifeTimeLine: some View {
            if let time = lifeTime {
                Section {
                    LabeledContent {
                        Text(verbatim: time.ofYourLife).monospacedDigit()
                    } label: {
                        Text.shell("Time")
                    }
                    .accessibilityIdentifier("native.converter.lifeTime")
                    NativeLifeShareText(hours: time.hours)
                }
            }
        }

        @ViewBuilder private var result: some View {
            switch outcome {
            case .empty, .ratesLoading:
                EmptyView()
            case .ratesUnreadable:
                Section { Text.shell("The saved rates could not be read. Enter a rate below.") }
                    .accessibilityIdentifier("native.converter.ratesUnreadable")
            case .invalidAmount:
                Section { Text.shell("Enter a valid amount.") }
            case .invalidRate:
                Section { Text.shell("Enter a positive rate.") }
            case .unavailable:
                Section {
                    Text.shell("No rate").font(Font.allo(.body, weight: .medium))
                    Text.shell("There is no saved rate for this pair. Add a manual rate or enter one below.")
                }
                .accessibilityIdentifier("native.converter.unavailable")
            case .value(let value):
                Section {
                    NativeConversionResult(value: value, hidden: hidden)
                } header: {
                    Text.shell("Estimate")
                } footer: {
                    Text.shell("A card issuer can use another rate and add fees, so the charge can differ.")
                }
            }
        }
    }

    private struct NativeConversionResult: View {
        let value: NativeConversion
        let hidden: Bool
        @Environment(\.locale) private var locale

        var body: some View {
            VStack(alignment: .leading, spacing: 6) {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text(verbatim: "≈\u{00A0}" + Localizer(locale: locale).money(value.converted))
                        .font(Font.allo(.body, weight: .medium)).monospacedDigit()
                        .accessibilityIdentifier("native.converter.result")
                    Text(verbatim: "1 \(value.original.currency.code) ≈ \(rateText) \(value.converted.currency.code)")
                        .monospacedDigit()
                }
                caption.font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
            .accessibilityElement(children: .combine)
        }

        @ViewBuilder private var caption: some View {
            switch value.route {
            case .entered:
                Text.shell("Rate entered for this calculation")
            case .cross(let via, _, _, _, _):
                Text.shell("Cross rate through \(via.code)")
                age
            case .direct, .inverse:
                age
            }
        }

        @ViewBuilder private var age: some View {
            HStack(spacing: 4) {
                if value.isManual {
                    Text.shell("Manual rate")
                } else {
                    Text(verbatim: value.sources.joined(separator: ", "))
                }
                if let date = value.rateDate.flatMap(NativeFinancialDay.display) {
                    Text(date, format: .dateTime.year().month().day())
                }
            }
            if let days = value.ageDays, days > NativeCurrencyConverter.freshDays {
                Label {
                    Text.shell("This rate is \(days) days old.")
                } icon: {
                    Image(systemName: "clock.badge.exclamationmark")
                }
                .accessibilityIdentifier("native.converter.oldRate")
            }
        }

        private var rateText: String {
            let decimal = value.sixDigitRateText ?? "?"
            return decimal.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
        }
    }

    extension NativeConverterSheet {
        private var lifeTime: FigureTime? {
            guard !hidden, let source, let today = ledger?.financialDay(referenceDate) else { return nil }
            do {
                let money = try LocalizedMoneyInput.parse(amount, currency: Currency(code: source), locale: locale)
                guard !money.isNegative else { return nil }
                return figures.lifeBlock { basis in
                    FigureBlock(entries: [
                        FigureEntry(
                            hours: basis.hours(money, on: today), money: ExactRational(money.amount),
                            as: .level, estimated: false)
                    ])
                }?.first
            } catch { return nil }
        }
    }
#endif
