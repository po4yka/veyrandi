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
                    .labeledContentStyle(NativeTransactionLabeledContentStyle())
                }
                if let date = NativeFinancialDay.display(event.dates.financialDate) {
                    Text(date, format: .dateTime.year().month().day()).font(.caption).foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private struct NativeTransactionLabeledContentStyle: LabeledContentStyle {
        @Environment(\.dynamicTypeSize) private var textSize

        func makeBody(configuration: Configuration) -> some View {
            if textSize.isAccessibilitySize {
                stacked(configuration)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        configuration.label.fixedSize(horizontal: true, vertical: true)
                        Spacer(minLength: 8)
                        configuration.content.foregroundStyle(.secondary)
                            .fixedSize(horizontal: true, vertical: true)
                    }
                    stacked(configuration)
                }
            }
        }

        private func stacked(_ configuration: Configuration) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                configuration.label
                ViewThatFits(in: .horizontal) {
                    configuration.content.fixedSize(horizontal: true, vertical: true)
                    ScrollView(.horizontal) {
                        configuration.content.fixedSize(horizontal: true, vertical: true)
                    }
                    .scrollIndicators(.visible)
                    // A scroll view is its own accessibility container, so the row's combine would drop the amount.
                    .accessibilityRepresentation { configuration.content }
                }
                .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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
