#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeConverterSheet: View {
        @Environment(\.nativeCurrencySession) private var session
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeLifeTime) private var lifeTime
        @State private var amount = ""
        @State private var source: String?
        @State private var target: String?
        @State private var enteredRate = ""

        init(source: Currency? = nil, target: Currency? = nil) {
            _source = State(initialValue: source?.code ?? "EUR")
            _target = State(initialValue: target?.code ?? "USD")
        }

        var body: some View {
            NavigationStack {
                LumenForm {
                    Section {
                        TextField(text: $amount) { Text.shell("Amount").foregroundStyle(Lumen.secondaryInk) }
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("native.converter.amount")
                        currencyPicker("From currency", selection: $source, identifier: "native.converter.from")
                        currencyPicker("To currency", selection: $target, identifier: "native.converter.to")
                        Button {
                            swap(&source, &target)
                        } label: {
                            Label {
                                Text.shell("Swap currencies")
                            } icon: {
                                Image(systemName: "arrow.up.arrow.down")
                            }
                        }
                        .accessibilityIdentifier("native.converter.swap")
                    }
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
                .accessibilityIdentifier("native.converter")
                .task { if session?.hasLoaded == false { await session?.load() } }
            }
        }

        private var rateSection: some View {
            Section {
                TextField(text: $enteredRate) {
                    Text.shell("Rate for this calculation").foregroundStyle(Lumen.secondaryInk)
                }
                .keyboardType(.decimalPad)
                .accessibilityIdentifier("native.converter.rate")
            } footer: {
                Text.shell("Leave it empty to use the saved rates. An estimate adds no record.")
            }
        }

        private func currencyPicker(
            _ title: LocalizedStringResource, selection: Binding<String?>, identifier: String
        ) -> some View {
            Picker(selection: selection) {
                NativeCurrencyOptions(identifier: identifier)
            } label: {
                Text(title)
            }
            .pickerStyle(.navigationLink)
            .accessibilityIdentifier(identifier)
        }

        private enum Outcome {
            case empty, invalid, unavailable
            case ratesLoading, ratesUnreadable
            case value(NativeConversion)
        }

        private var outcome: Outcome {
            guard !amount.trimmingCharacters(in: .whitespaces).isEmpty else { return .empty }
            guard let source, let target, source != target, let from = Currency(isoCode: source),
                let targetCurrency = Currency(isoCode: target),
                let money = LocalizedMoneyInput.money(amount, currency: from, locale: locale)
            else { return .invalid }
            if !enteredRate.trimmingCharacters(in: .whitespaces).isEmpty {
                do {
                    let rate = try NativeEntryRateInput.parse(enteredRate, locale: locale)
                    return .value(try NativeCurrencyConverter.convert(money, to: targetCurrency, enteredRate: rate))
                } catch is DomainValidationError {
                    return .invalid
                } catch {
                    NativeFailureLog.record("converter entered rate", error)
                    return .invalid
                }
            }
            guard let rates = session?.value?.activeRates else {
                return session?.isLoading == true ? .ratesLoading : .ratesUnreadable
            }
            guard let today = NativeFinancialDay.current(referenceDate) else { return .unavailable }
            do {
                guard
                    let value = try NativeCurrencyConverter.convert(
                        money, to: targetCurrency, rates: rates, today: today)
                else { return .unavailable }
                return .value(value)
            } catch {
                NativeFailureLog.record("converter saved rates", error)
                return .unavailable
            }
        }

        private var lifeTimeValue: NativeLifeTimeValue? {
            guard !hidden, let source, let today = NativeFinancialDay.current(referenceDate) else { return nil }
            do {
                let money = try LocalizedMoneyInput.parse(amount, currency: Currency(code: source), locale: locale)
                return money.isNegative ? nil : lifeTime?.value(of: money, on: today)
            } catch { return nil }
        }

        @ViewBuilder private var lifeTimeLine: some View {
            if let value = lifeTimeValue {
                Section {
                    LabeledContent {
                        Text(verbatim: Localizer(locale: locale).lifeOfYours(value)).monospacedDigit()
                    } label: {
                        Text.shell("Time")
                    }
                    .accessibilityIdentifier("native.converter.lifeTime")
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
            case .invalid:
                Section { Text.shell("Check the amount, the two currencies, and the rate.") }
            case .unavailable:
                Section {
                    Text.shell("No rate").font(.headline)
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
                        .font(.title2.weight(.semibold)).monospacedDigit()
                        .accessibilityIdentifier("native.converter.result")
                    Text(verbatim: "1 \(value.original.currency.code) ≈ \(rateText) \(value.converted.currency.code)")
                        .monospacedDigit()
                }
                caption.font(.caption).foregroundStyle(Lumen.secondaryInk)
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
            let decimal: String
            do {
                let policy = try DecimalQuantization(scale: 6)
                decimal = try value.rate.quantized(using: policy).value.canonicalString
            } catch {
                NativeFailureLog.record("converter rate text", error)
                decimal = "?"
            }
            return decimal.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
        }
    }
#endif
