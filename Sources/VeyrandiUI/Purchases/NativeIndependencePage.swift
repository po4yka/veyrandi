#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeIndependencePage: View {
        let session: NativePurchaseSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(ShellState.self) private var shell
        @State private var spending = ""
        @State private var saving = ""
        @State private var savings = ""
        @State private var withdrawal = ""
        @State private var real = ""
        @State private var cost = ""
        @State private var yearly = false
        @State private var problem: LocalizedStringKey?

        private var stored: NativeIndependenceInputs? { session.book.settings.independence }

        private var currency: Currency? {
            stored?.currency ?? currencySession?.value?.reportingCurrency
                ?? ledger.book?.units.first(where: { $0.metadata.state.isActive })?.currency
        }

        var body: some View {
            LumenForm {
                if hidden {
                    Section {
                        Text.shell("Amounts are hidden").accessibilityIdentifier("native.independence.hidden")
                        Button {
                            shell.setAmountsHidden(false)
                        } label: {
                            Text.shell("Show amounts")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.independence.showAmounts")
                    } footer: {
                        Text.shell("Shows amounts across the app.")
                    }
                } else {
                    inputs
                    if let stored { NativeIndependenceResult(inputs: stored, cost: $cost, yearly: $yearly) }
                }
            }
            .accessibilityIdentifier("native.independence")
            .navigationTitle(Text.shell("Financial independence")).toolbarTitleDisplayMode(.inline)
            .settingsSheetClose()
            .onAppear(perform: fill)
        }

        private var inputs: some View {
            Section {
                field("Yearly spending", $spending, id: "spending")
                field("Yearly saving", $saving, id: "saving")
                field("Current savings", $savings, id: "savings")
                field("Withdrawal rate, %", $withdrawal, id: "withdrawal", unit: "")
                field("Real yearly return, %", $real, id: "return", unit: "")
                Button {
                    Task { await save() }
                } label: {
                    Text.shell("Save")
                }
                .accessibilityIdentifier("native.independence.save")
                if let problem {
                    Text.shell(problem).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.independence.invalid")
                }
            } header: {
                Text.shell("Scenario")
            } footer: {
                Text.shell("independence.references")
            }
        }

        private func field(
            _ title: LocalizedStringKey, _ text: Binding<String>, id: String, unit: String? = nil
        ) -> some View {
            LabeledContent {
                HStack(spacing: 8) {
                    TextField(text: text, prompt: Text(verbatim: "0")) { Text.shell(title) }
                        .keyboardType(.numbersAndPunctuation)
                        .multilineTextAlignment(.trailing)
                        .accessibilityIdentifier("native.independence.\(id)")
                    if let shown = unit ?? currency?.code, !shown.isEmpty {
                        Text(verbatim: shown).foregroundStyle(Lumen.secondaryInk)
                    }
                }
            } label: {
                Text.shell(title)
            }
        }

        private func fill() {
            guard let stored, spending.isEmpty else { return }
            spending = LocalizedMoneyInput.text(stored.spending, locale: locale)
            saving = LocalizedMoneyInput.text(stored.saving, locale: locale)
            savings = LocalizedMoneyInput.text(stored.savings, locale: locale)
            withdrawal = NativeIndependenceText.percent(stored.withdrawalPercent, locale: locale)
            real = NativeIndependenceText.percent(stored.realReturnPercent, locale: locale)
        }

        private func save() async {
            guard let currency else {
                problem = "Set a reporting currency in Settings."
                return
            }
            guard let spent = LocalizedMoneyInput.money(spending, currency: currency, locale: locale),
                let saved = LocalizedMoneyInput.money(saving, currency: currency, locale: locale),
                let held = LocalizedMoneyInput.money(savings, currency: currency, locale: locale)
            else {
                problem = "Enter a valid amount."
                return
            }
            guard let rate = Self.decimal(withdrawal, locale: locale), let growth = Self.decimal(real, locale: locale)
            else {
                problem = "Enter a valid percent."
                return
            }
            do {
                let value = try NativeIndependenceInputs(
                    spending: spent, saving: saved, savings: held, withdrawalPercent: rate,
                    realReturnPercent: growth)
                let saved = await session.update { $0.settings.independence = value }
                problem = saved ? nil : "The scenario could not be saved. Try again."
            } catch {
                problem = "Enter a valid amount."
            }
        }

        static func decimal(_ text: String, locale: Locale) -> ExactDecimal? {
            NativeLocalizedDecimalInput.value(text, maximumFractionDigits: 4, localeIdentifier: locale.identifier)
        }
    }

    struct NativeIndependenceResult: View {
        let inputs: NativeIndependenceInputs
        @Binding var cost: String
        @Binding var yearly: Bool
        @Environment(\.locale) private var locale

        var body: some View {
            let text = Localizer(locale: locale)
            Section {
                switch IndependenceEngine.scenario(inputs.scenario) {
                case .success(let scenario):
                    LabeledContent {
                        Text(verbatim: NativeIndependenceText.target(scenario.target, inputs: inputs, locale: locale))
                            .monospacedDigit()
                    } label: {
                        Text.shell("Target")
                    }
                    .accessibilityIdentifier("native.independence.target")
                    LabeledContent {
                        Text(verbatim: text.scenarioYears(scenario.years)).monospacedDigit()
                    } label: {
                        Text.shell("Time to target")
                    }
                    .accessibilityIdentifier("native.independence.time")
                case .failure(let gap):
                    NativeIndependenceText.gap(.independence(gap))
                        .accessibilityIdentifier("native.independence.unavailable")
                }
            } header: {
                Text.shell("Result")
            } footer: {
                Text.shell("A scenario from your inputs, not a forecast.")
            }
            Section {
                LabeledContent {
                    HStack(spacing: 8) {
                        TextField(text: $cost, prompt: Text(verbatim: "0")) { Text.shell("Cost") }
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("native.independence.cost")
                        Text(verbatim: inputs.currency.code).foregroundStyle(Lumen.secondaryInk)
                    }
                } label: {
                    Text.shell("Cost")
                }
                Toggle(isOn: $yearly) { Text.shell("Every year") }
                    .accessibilityIdentifier("native.independence.yearly")
                if let money = LocalizedMoneyInput.money(cost, currency: inputs.currency, locale: locale) {
                    LabeledContent {
                        NativeIndependenceText.line(inputs.delay(of: money, yearly: yearly), locale: locale)
                            .monospacedDigit()
                    } label: {
                        Text.shell("Delay")
                    }
                    .accessibilityIdentifier("native.independence.delay")
                }
            } header: {
                Text.shell("Try a cost")
            }
        }
    }

    @MainActor enum NativeIndependenceText {
        static func percent(_ value: ExactDecimal, locale: Locale) -> String {
            value.decimalValue.formatted(.number.locale(locale).grouping(.never))
        }

        static func target(_ target: Double, inputs: NativeIndependenceInputs, locale: Locale) -> String {
            ExactDecimal(integer: Int64(target.rounded(.up))).decimalValue.formatted(
                .currency(code: inputs.currency.code).locale(locale).precision(.fractionLength(0)))
        }

        static func assumptions(_ inputs: NativeIndependenceInputs, locale: Locale) -> String {
            let rate = percent(inputs.withdrawalPercent, locale: locale)
            let real = percent(inputs.realReturnPercent, locale: locale)
            return Localizer(locale: locale)("independence.rates \(rate) \(real)")
        }

        static func line(_ line: NativeCheckLine<NativeIndependenceDelay>, locale: Locale) -> Text {
            switch line {
            case .value(let value):
                let years = value.delay.years
                guard years > 0 else { return Text.shell("No delay") }
                return Text.shell("\(Localizer(locale: locale).scenarioYears(years)) later")
            case .unavailable(let reason): return gap(reason)
            }
        }

        static func gap(_ gap: NativeCheckGap) -> Text {
            switch gap {
            case .independence(.noSaving): Text.shell("Not available: No yearly saving after this cost")
            case .independence(.noWithdrawalRate): Text.shell("Not available: No withdrawal rate")
            case .independence(.returnAtOrBelowTotalLoss):
                Text.shell("Not available: The real return loses all savings")
            case .independence(.unreachable): Text.shell("Not available: Savings never reach the target")
            case .independence: Text.shell("Not available: Check the scenario inputs")
            default: Text.shell("Not available: Set a scenario in Personal facts")
            }
        }
    }

    extension Localizer {
        func scenarioYears(_ years: Double) -> String {
            guard years > 0 else { return self("Reached") }
            let days = years * 365.25
            guard days >= 1 else { return self("Less than a day") }
            guard days >= 365 else { return self("\(Int(days.rounded(.up))) days") }
            let shown = years.formatted(.number.locale(locale).precision(.fractionLength(1)))
            return self("independence.years \(shown)")
        }
    }
#endif
