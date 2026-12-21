#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeInvestmentTradeFacts: View {
        let value: NativeInvestmentTradePrepared
        let locale: Locale
        let spaceName: String?
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            Section {
                identityFacts
                number(
                    "Trade quantity", value.review.trade.terms.quantity, id: "native.investment.trade.review.quantity")
                money("Gross trade amount", value.review.trade.terms.gross, id: "native.investment.trade.review.gross")
                money("Fee", value.review.trade.terms.fees, id: "native.investment.trade.review.fee")
                projectedFacts
                if let date = NativeFinancialDay.display(value.review.trade.terms.date) {
                    LabeledContent {
                        Text(date, style: .date).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Date")
                    }
                }
                LabeledContent {
                    policy
                } label: {
                    Text.shell("Cost policy")
                }
                selectedLotFacts
                Text.shell("This records a local trade. It does not instruct a broker.").font(Font.allo(.footnote))
            }
        }
        private var identityFacts: some View {
            Group {
                Text(
                    verbatim: hidden
                        ? Localizer(locale: locale)("Investment holding") : value.asset.asset.definition.name)
                LabeledContent {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Amounts are hidden")
                            : spaceName ?? Localizer(locale: locale)("Unavailable")
                    ).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Space")
                }
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        Text.shell(value.review.trade.terms.side == .buy ? "Buy" : "Sell")
                    }
                } label: {
                    Text.shell("Trade side")
                }
                LabeledContent {
                    Text(verbatim: NativeNameMask.name(value.account.name, hidden: hidden)).foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Account")
                }
                Text(verbatim: value.cashUnit.currency.code)
            }
        }
        @ViewBuilder private var policy: some View {
            switch value.review.source.position.basis.costPolicy {
            case .fifo: Text.shell("FIFO")
            case .average: Text.shell("Average cost")
            case .selectedLots: Text.shell("Selected lots")
            }
        }
        @ViewBuilder private var selectedLotFacts: some View {
            ForEach(value.review.selectedLots, id: \.lot.id) { selection in
                if let lot = value.review.source.records.lots.first(where: { $0.id == selection.lot.id }) {
                    if let date = NativeFinancialDay.display(lot.basis.acquired) {
                        LabeledContent {
                            Text(date, style: .date).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Lot acquired")
                        }
                    }
                }
                number(
                    "Selected lot quantity", selection.quantity,
                    id: "native.investment.trade.review.lot." + selection.lot.id.rawValue.uuidString)
            }
        }
        private var projectedFacts: some View {
            Group {
                number(
                    "Position quantity after trade", value.projection.after.holding.value?.quantity,
                    id: "native.investment.trade.review.afterQuantity")
                quantityMoney(
                    "Paid for the whole holding", value.projection.after.holding.value?.currentBasis,
                    id: "native.investment.trade.review.afterCost", missing: "Purchase cost unknown")
                if value.review.trade.terms.side == .sell {
                    quantityMoney(
                        "Realized gain", value.projection.disposal?.realizedGain,
                        id: "native.investment.trade.review.gain", missing: "Unknown realized gain")
                }
                balance(
                    "Cash before trade", value.projection.beforeBalances,
                    id: "native.investment.trade.review.beforeCash")
                balance("Cash after trade", value.projection.balances, id: "native.investment.trade.review.afterCash")
            }
        }
        private func balance(_ title: LocalizedStringKey, _ values: [LedgerUnitBalance], id: String) -> some View {
            let balance = values.first { $0.unit.id == value.cashUnit.id }
            let money: Money? = if case .anchored(let amount) = balance?.basis { amount } else { nil }
            return self.money(title, money, id: id)
        }
        private func number(_ title: LocalizedStringKey, _ number: ExactDecimal?, id: String) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if let number {
                    Text(
                        verbatim: number.decimalValue.formatted(
                            .number.locale(locale).precision(.fractionLength(0...38)))
                    ).monospacedDigit()
                } else {
                    Text.shell("Unavailable")
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
        private func quantityMoney(
            _ title: LocalizedStringKey, _ quantity: ExactQuantity?, id: String, missing: LocalizedStringKey
        ) -> some View {
            let formatted = quantity.flatMap { Localizer(locale: locale).capitalAmount($0) }
            return LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if let formatted {
                    Text(verbatim: formatted).monospacedDigit().fixedSize(horizontal: false, vertical: true)
                } else {
                    Text.shell(missing)
                }
            } label: {
                Text.shell(title).fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
        private func money(
            _ title: LocalizedStringKey, _ money: Money?, id: String,
            missing: LocalizedStringKey = "Unavailable"
        ) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if let money {
                    Text(verbatim: Localizer(locale: locale).money(money)).monospacedDigit()
                } else {
                    Text.shell(missing)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
    }
#endif
