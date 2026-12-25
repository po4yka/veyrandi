#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeInvestmentTradeHistory: View {
        let source: InvestmentHoldingPlan
        var focused: AccessibilityFocusState<EntityID<Trade>?>.Binding
        let reverse: (Trade) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !source.records.trades.isEmpty {
                Section {
                    ForEach(trades, id: \.id) { trade in
                        row(trade)
                        if trade.metadata.state.hasFinancialEffect {
                            Button(role: .destructive) {
                                reverse(trade)
                            } label: {
                                Text.shell("Reverse trade")
                            }
                            .buttonStyle(.actionCapsule)
                            .disabled(!source.position.metadata.state.isActive || ledger.isSaving || ledger.isLoading)
                            .accessibilityIdentifier("native.investment.trade.reverse." + trade.id.rawValue.uuidString)
                        }
                    }
                } header: {
                    Text.shell("Trade history").accessibilityIdentifier("native.investment.trade.history")
                }
            }
        }

        private var trades: [Trade] {
            source.records.trades.sorted {
                $0.terms.date == $1.terms.date
                    ? $0.metadata.createdAt > $1.metadata.createdAt : $0.terms.date > $1.terms.date
            }
        }

        private func row(_ trade: Trade) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                title(trade).font(Font.allo(.body, weight: .medium))
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text(
                        verbatim: trade.terms.quantity.decimalValue.formatted(
                            .number.locale(locale).precision(.fractionLength(0...38)))
                    ).monospacedDigit()
                    Text(verbatim: Localizer(locale: locale).money(trade.terms.gross)).monospacedDigit()
                }
                if !trade.metadata.state.hasFinancialEffect {
                    Text.shell("Reversed").font(Font.allo(.subheadline, weight: .medium))
                    if !hidden, let reason = reason(of: trade) {
                        Text(verbatim: reason).font(Font.allo(.subheadline))
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityFocused(focused, equals: trade.id)
            .accessibilityIdentifier("native.investment.trade.row." + trade.id.rawValue.uuidString)
        }

        @ViewBuilder private func title(_ trade: Trade) -> some View {
            let date =
                NativeFinancialDay.display(trade.terms.date)?.formatted(
                    Date.FormatStyle(date: .abbreviated, time: .omitted).shown(in: locale)) ?? ""
            if hidden {
                Text(verbatim: date)
            } else if trade.terms.side == .buy {
                Text.shell("\(date) · Purchase")
            } else {
                Text.shell("\(date) · Sale")
            }
        }

        private func reason(of trade: Trade) -> String? {
            ledger.book?.journal.last { record in
                record.command.operations.contains { operation in
                    if case .reviewedInvestmentReversal(let review) = operation { return review.trade == trade.id }
                    return false
                }
            }?.command.reason
        }
    }
#endif
