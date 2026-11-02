#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeDebtDetail: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let debtID: EntityID<Debt>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var editing = false
        @State private var repaying = false
        private var source: DebtPlan? { ledger.book?.capital.debts.first { $0.debt.id == debtID } }
        private var position: DebtPosition? {
            guard let source, let read = ledger.financialRead, let cutoff = NativeFinancialDay.current(referenceDate),
                let context = try? FinancialCalculationContext(
                    basis: read.basis, cutoff: cutoff, reportingCurrency: source.debt.definition.principal.currency),
                let input = try? source.calculation(events: read.ledger.events)
            else { return nil }
            return try? DebtEngine.evaluate(input, context: context, currentBasis: read.basis).value
        }
        var body: some View {
            List {
                if let source {
                    Section {
                        Text(
                            verbatim: hidden ? Localizer(locale: locale)("Debt") : source.debt.definition.name)
                        quantity("Remaining principal", position?.principal, id: "native.debt.remaining")
                        quantity("Accrued interest", position?.interest, id: "native.debt.interest")
                        quantity("Debt fees", position?.fees, id: "native.debt.fees")
                        quantity("Overpayment credit", position?.overpayment, id: "native.debt.credit")
                        if let day = NativeFinancialDay.display(source.opened) {
                            LabeledContent {
                                Text(day, style: .date).foregroundStyle(Color.primary)
                            } label: {
                                Text.shell("Opened on").foregroundStyle(Color.primary)
                            }
                        }
                        Button {
                            editing = true
                        } label: {
                            Text.shell("Edit")
                        }
                        .buttonStyle(.actionCapsule)
                        .disabled(!source.debt.metadata.state.isActive).accessibilityIdentifier("native.debt.edit")
                        Button {
                            repaying = true
                        } label: {
                            Text.shell("Record repayment")
                        }
                        .buttonStyle(.actionCapsule)
                        .disabled(!source.debt.metadata.state.isActive || position == nil)
                        .accessibilityIdentifier("native.debt.repay")
                    }
                    settlements(source)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            }
            .navigationTitle(Text.shell("Personal debts")).toolbarTitleDisplayMode(.inline)
            .sheet(isPresented: $editing) {
                if let source, let input = try? NativeDebtInput(editing: source) {
                    NativeDebtForm(input: input, locale: locale)
                }
            }
            .sheet(isPresented: $repaying) {
                if let source, let cutoff = NativeFinancialDay.current(referenceDate) {
                    NativeDebtRepaymentForm(
                        input: .init(
                            source: source, cutoff: cutoff,
                            timeZoneIdentifier: TimeZone.current.identifier), locale: locale)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            }
        }
        private func settlements(_ source: DebtPlan) -> some View {
            Section {
                ForEach(source.settlements, id: \.settlement.id) { value in
                    LabeledContent {
                        if hidden {
                            Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                        } else {
                            Text(verbatim: Localizer(locale: locale).money(value.settlement.amounts.principal))
                                .foregroundStyle(Color.primary)
                        }
                    } label: {
                        if let day = NativeFinancialDay.display(value.date) {
                            Text(day, style: .date).foregroundStyle(Color.primary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(
                        "native.debt.settlement.\(value.settlement.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell("Repayments").foregroundStyle(Color.primary)
            }
        }

        private func quantity(_ title: LocalizedStringKey, _ value: ExactQuantity?, id: String) -> some View {
            let projected = value.flatMap { quantity -> QuantizedMoney? in
                guard case .money(let currency) = quantity.unit else { return nil }
                return try? MoneyCalculations.quantize(quantity, using: .init(scale: currency.minorUnits))
            }
            return LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else if let projected {
                    Text(
                        verbatim: (projected.quantization.wasRounded ? "≈ " : "")
                            + Localizer(locale: locale).money(projected.money)
                    )
                    .monospacedDigit().foregroundStyle(Color.primary)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title).foregroundStyle(Color.primary)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
    }
#endif
