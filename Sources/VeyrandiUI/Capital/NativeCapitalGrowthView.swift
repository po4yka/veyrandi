#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Opens the growth scenario from today's net worth in the reporting currency.
    struct NativeCapitalGrowthLink: View {
        let netWorth: Money?
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.locale) private var locale
        @State private var open = false

        var body: some View {
            Section {
                Button {
                    open = true
                } label: {
                    Text.shell("Growth scenario")
                }
                .disabled(currency?.value?.reportingCurrency == nil)
                .accessibilityIdentifier("native.growth.open")
            }
            .sheet(isPresented: $open) {
                if let reporting = currency?.value?.reportingCurrency {
                    NativeCapitalGrowthView(start: netWorth, currency: reporting, locale: locale)
                }
            }
        }
    }

    /// Possible future capital from the person's assumptions. The estimate changes no records.
    struct NativeCapitalGrowthView: View {
        let currency: Currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var startText: String
        @State private var contributionText = ""
        @State private var withdraws = false
        @State private var returnText = ""
        @State private var inflationText = ""
        @State private var feeText = ""
        @State private var taxText = ""
        @State private var years = 10

        init(start: Money?, currency: Currency, locale: Locale) {
            self.currency = currency
            let shown = start.flatMap { $0.isNegative ? nil : $0.amount.decimalValue }
            _startText = State(initialValue: shown?.formatted(.number.locale(locale).grouping(.never)) ?? "")
        }

        var body: some View {
            NavigationStack {
                Form {
                    assumptions
                    NativeCapitalGrowthResultSection(result: result, years: years)
                }
                .navigationTitle(Text.shell("Growth scenario"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                        .accessibilityIdentifier("native.growth.done")
                    }
                }
            }
        }

        private var assumptions: some View {
            Section {
                field("Starting capital", text: $startText, id: "native.growth.start")
                Picker(selection: $withdraws) {
                    Text.shell("Monthly contribution").tag(false)
                    Text.shell("Monthly withdrawal").tag(true)
                } label: {
                    Text.shell("Monthly flow")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("native.growth.direction")
                field(
                    withdraws ? "Monthly withdrawal" : "Monthly contribution", text: $contributionText,
                    id: "native.growth.contribution")
                field("Return per year, %", text: $returnText, id: "native.growth.return")
                field("Inflation per year, %", text: $inflationText, id: "native.growth.inflation")
                field("Fees per year, %", text: $feeText, id: "native.growth.fees")
                field("Tax on gains, %", text: $taxText, id: "native.growth.tax")
                Stepper(value: $years, in: NativeCapitalGrowthProjection.years) {
                    Text.shell("\(years) years")
                }
                .accessibilityIdentifier("native.growth.years")
            } header: {
                Text.shell("Assumptions")
            }
        }

        private func field(_ title: LocalizedStringKey, text: Binding<String>, id: String) -> some View {
            LabeledContent {
                TextField(text: text) { Text(verbatim: "0") }
                    .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                    .accessibilityIdentifier(id).accessibilityLabel(Text.shell(title))
            } label: {
                Text.shell(title)
            }
        }

        private func decimal(_ text: String) -> ExactDecimal? {
            guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return .zero }
            return try? NativeLocalizedDecimalInput.parse(
                text, maximumFractionDigits: 4, localeIdentifier: locale.identifier)
        }

        private var result: NativeCapitalGrowthResult? {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate),
                let start = decimal(startText), let flow = decimal(contributionText),
                let rate = decimal(returnText), let inflation = decimal(inflationText), let fee = decimal(feeText),
                let tax = decimal(taxText)
            else { return nil }
            var input = NativeCapitalGrowthInput(start: Money(start, currency: currency))
            let flowMoney = Money(flow, currency: currency)
            guard let signed = withdraws ? try? flowMoney.negated() : flowMoney else { return nil }
            input.monthlyContribution = signed
            input.annualReturnPercent = rate; input.annualInflationPercent = inflation
            input.annualFeePercent = fee; input.taxPercent = tax; input.years = years
            return try? NativeCapitalGrowthProjection.calculate(input, read: read, today: today)
        }
    }

    /// The end values of the scenario, or the month it runs out of capital.
    private struct NativeCapitalGrowthResultSection: View {
        let result: NativeCapitalGrowthResult?
        let years: Int

        var body: some View {
            Section {
                if let result {
                    if let depletion = result.depletion, let date = NativeFinancialDay.display(depletion.date) {
                        Text.shell("Capital runs out in \(date.formatted(.dateTime.month(.wide).year()))")
                            .accessibilityIdentifier("native.growth.depleted")
                    }
                    row("Value", result.nominal, id: "native.growth.nominal")
                    row("In today's money", result.real, id: "native.growth.real")
                    row("Paid in", result.contributed, id: "native.growth.contributed")
                    row("Fees", result.fees, id: "native.growth.feesTotal")
                    row("Tax", result.tax, id: "native.growth.taxTotal")
                } else {
                    Text.shell("Check the assumptions").accessibilityIdentifier("native.growth.invalid")
                }
            } header: {
                Text.shell("In \(years) years")
            } footer: {
                Text.shell("An estimate from these assumptions. Records stay unchanged.")
            }
        }

        private func row(_ title: LocalizedStringKey, _ value: ExactQuantity, id: String) -> some View {
            LabeledContent {
                OverviewAmount(
                    money: OverviewPresentation.money(value), estimated: OverviewPresentation.wasRounded(value))
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
    }
#endif
