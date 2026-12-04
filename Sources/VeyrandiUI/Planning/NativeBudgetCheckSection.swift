#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension View {
        func budgetCheck(
            _ warnings: Binding<[NativeBudgetWarning]?>, input: NativeBudgetInput, amounts: NativeBudgetAmounts?
        ) -> some View {
            modifier(NativeBudgetCheckLoader(warnings: warnings, input: input, amounts: amounts))
        }
    }

    private struct NativeBudgetCheckLoader: ViewModifier {
        @Binding var warnings: [NativeBudgetWarning]?
        let input: NativeBudgetInput
        let amounts: NativeBudgetAmounts?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currency

        private struct Key: Hashable {
            let input: NativeBudgetInput
            let amounts: NativeBudgetAmounts?
            let basis: CalculationReadBasis?
            let today: FinancialDate?
            let rates: [ExchangeRateBasis]
        }

        private var key: Key {
            .init(
                input: input, amounts: amounts, basis: ledger.financialRead?.basis,
                today: NativeFinancialDay.current(referenceDate), rates: currency?.value?.activeRates ?? [])
        }

        func body(content: Content) -> some View {
            content.task(id: key) { await reload(key) }
        }

        private func reload(_ key: Key) async {
            guard let read = ledger.financialRead, let today = key.today, key.input.currency != nil else {
                warnings = nil
                return
            }
            let result = await offMainActor {
                NativeBudgetCheck.warnings(
                    input: key.input, amounts: key.amounts, read: read, rates: key.rates, today: today)
            }
            if !Task.isCancelled, ledger.financialRead?.basis == read.basis { warnings = result }
        }
    }

    struct NativeBudgetCheckGroup: View {
        let warnings: [NativeBudgetWarning]
        var open: (EntityID<BudgetRule>) -> Void = { _ in }
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures

        var body: some View {
            Section {
                let rows = Array(NativeBudgetWarningText.rows(warnings, hidden: hidden).enumerated())
                ForEach(rows, id: \.offset) { index, row in
                    switch row {
                    case .amountsHidden:
                        Label {
                            Text.shell("Amounts are hidden")
                        } icon: {
                            Image(systemName: "eye.slash").accessibilityHidden(true)
                        }
                        .accessibilityIdentifier("native.budget.check.hidden")
                    case .noWarnings:
                        Label {
                            Text.shell("No warnings.")
                        } icon: {
                            Image(systemName: "checkmark").accessibilityHidden(true)
                        }
                        .accessibilityIdentifier("native.budget.check.none")
                    case .warning(let warning):
                        if case .belowSpent(let rule, _, _, _) = warning.kind {
                            Button {
                                open(rule)
                            } label: {
                                label(warning).foregroundStyle(Color.primary)
                            }
                            .accessibilityIdentifier("native.budget.check.\(index)")
                        } else {
                            label(warning).accessibilityIdentifier("native.budget.check.\(index)")
                        }
                    }
                }
            } header: {
                Text.shell("Check")
            }
        }

        private func label(_ warning: NativeBudgetWarning) -> some View {
            Label {
                Text(
                    verbatim: NativeBudgetWarningText.text(
                        warning, locale: locale, hidden: hidden,
                        time: { figures.text($0, on: NativeFinancialDay.current(referenceDate), as: .cost)?.shown }))
            } icon: {
                Image(systemName: NativeBudgetWarningText.symbol(warning))
                    .foregroundStyle(
                        warning.isInformation
                            ? Color("ShellSecondaryLabel", bundle: .module) : Color("OverviewWarning", bundle: .module)
                    )
                    .accessibilityHidden(true)
            }
            .accessibilityElement(children: .combine)
        }
    }
#endif
