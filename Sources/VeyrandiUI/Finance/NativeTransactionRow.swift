#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore

    struct NativeTransactionRow: View {
        let event: LedgerEvent
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            VStack(alignment: .leading, spacing: 6) {
                if !hidden, let note = event.content.note, !note.isEmpty { Text(verbatim: note) }
                ForEach(event.components, id: \.id) { component in
                    LabeledContent {
                        if hidden {
                            Text(HeroFigure.parts(for: .hidden(component.amount.currency), locale: locale))
                                .accessibilityLabel(Text.shell("Amounts are hidden"))
                        } else {
                            Text(verbatim: Localizer(locale: locale).money(component.amount)).monospacedDigit()
                        }
                    } label: {
                        Text.shell(LocalizedStringKey(hidden ? "Record" : component.purpose.nativeTitle))
                    }
                }
                if let date = NativeFinancialDay.display(event.dates.financialDate) {
                    Text(date, format: .dateTime.year().month().day()).font(.caption).foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    extension ComponentPurpose {
        var nativeTitle: String {
            switch self {
            case .expense: "Expense"
            case .income: "Income"
            case .transferPrincipal: "Transfer"
            case .fee: "Fee"
            case .refund: "Refund"
            case .interest: "Interest"
            case .reconciliation: "Reconciliation"
            case .assetPrincipal: "Asset principal"
            case .debtPrincipal: "Debt principal"
            case .depositExposure: "Deposit"
            case .depositReturn: "Deposit return"
            case .retainedDeposit: "Retained deposit"
            }
        }
    }
#endif
