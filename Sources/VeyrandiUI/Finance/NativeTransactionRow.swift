#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore

    struct NativeTransactionRow: View {
        let event: LedgerEvent
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.verticalSizeClass) private var verticalSizeClass

        var body: some View {
            Group {
                if verticalSizeClass == .compact {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            rowContent
                        }
                        .labeledContentStyle(NativeTransactionInlineLabelStyle())
                        .fixedSize(horizontal: true, vertical: false)
                        stackedContent
                    }
                } else {
                    stackedContent
                }
            }
            .accessibilityElement(children: .combine)
        }

        private var stackedContent: some View {
            VStack(alignment: .leading, spacing: 6) { rowContent }
        }

        @ViewBuilder private var rowContent: some View {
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
    }

    private struct NativeTransactionInlineLabelStyle: LabeledContentStyle {
        func makeBody(configuration: Configuration) -> some View {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                configuration.label.fixedSize(horizontal: true, vertical: false)
                configuration.content.fixedSize(horizontal: true, vertical: false)
            }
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
