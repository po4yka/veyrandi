import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacConverter: View {
    let ledger: MacLedger
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openSettings) private var openSettings
    @State private var from = "USD"
    @State private var destination = "EUR"
    @State private var amount = ""
    @State private var rate = ""
    @State private var cleared = false
    @State private var loaded = false
    @FocusState private var focus: Bool

    var body: some View {
        VStack {
            Form {
                Section("Currency converter") {
                    TextField("Amount", text: $amount).focused($focus).accessibilityIdentifier("convertAmount")
                    currency("From", selection: $from)
                    Button("Swap currencies", systemImage: "arrow.up.arrow.down") {
                        let prior = from
                        from = destination
                        destination = prior
                    }.disabled(from == destination)
                    currency("To", selection: $destination)
                    TextField("Rate for this calculation", text: $rate).accessibilityIdentifier("convertRate")
                    if cleared && rate.isEmpty { Text("Enter a new rate for this pair.") }
                }
                if !amount.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Section("Result") { result }
                }
            }.formStyle(.grouped)
            HStack {
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }.padding()
        }.frame(width: 440, height: 475)
            .task {
                guard !loaded else { return }
                loaded = true
                await ledger.loadCurrencies()
                destination =
                    ledger.currencies?.reportingCurrency?.code ?? ledger.read?.ledger.units.first?.currency.code
                    ?? "EUR"
                from = destination == "USD" ? "EUR" : "USD"
                focus = true
            }
            .onChange(of: from) { clearRate() }
            .onChange(of: destination) { clearRate() }
    }

    private func currency(_ title: LocalizedStringKey, selection: Binding<String>) -> some View {
        Picker(title, selection: selection) {
            ForEach(Currency.supportedCodes, id: \.self) { code in Text(verbatim: code).tag(code) }
        }
    }

    private func clearRate() {
        if !rate.isEmpty { rate = ""; cleared = true }
    }

    @ViewBuilder private var result: some View {
        if from == destination {
            Text("Choose two different currencies.")
        } else if let original = Currency(supportedCode: from), let target = Currency(supportedCode: destination),
            let money = LocalizedMoneyInput.money(amount, currency: original, locale: locale)
        {
            if !rate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                if let entered = NativeEntryRateInput.value(rate, locale: locale),
                    let conversion = NativeCurrencyConverter.conversionIfAvailable(
                        money, to: target, enteredRate: entered)
                {
                    converted(conversion)
                    Text("Rate entered for this calculation")
                } else {
                    Text("Enter a positive rate.")
                }
            } else if ledger.currencyFailed {
                Button("Retry") { Task { await ledger.loadCurrencies() } }
            } else if let rates = ledger.currencies?.activeRates, let today = MacFinancialDateText.localDay(Date()),
                let conversion = NativeCurrencyConverter.conversionIfAvailable(
                    money, to: target, rates: rates, today: today)
            {
                converted(conversion)
                if let day = conversion.rateDate { MacFinancialDateText(day: day) }
                Text(verbatim: conversion.sources.formatted(.list(type: .and, width: .narrow).locale(locale)))
                if let age = conversion.ageDays, age > NativeCurrencyConverter.freshDays {
                    Text("The rate is out of date.")
                }
            } else {
                Text("No rate for this pair. Enter a rate for this calculation.")
                Button("Add a rate") {
                    ledger.settingsRequest = MacSettingsRequest(tab: .currencies, rate: original)
                    openSettings()
                    dismiss()
                }.accessibilityIdentifier("convertAddRate")
            }
        } else {
            Text("Enter an amount.")
        }
    }

    @ViewBuilder private func converted(_ value: NativeConversion) -> some View {
        LumenMoneyText(money: value.converted, size: .card, estimated: true).accessibilityIdentifier("convertedAmount")
        if let text = value.sixDigitRateText {
            let style = Decimal.FormatStyle(locale: locale).grouping(.never).precision(.fractionLength(0...6))
            let shown = Decimal(string: text)?.formatted(style) ?? text
            let one = 1.formatted(.number.locale(locale))
            Text(verbatim: "\(one) \(from) ≈\u{00A0}\(shown) \(destination)").monospacedDigit()
        }
    }
}
