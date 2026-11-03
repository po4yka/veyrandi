#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The reviewed effect of one trade reversal: the reason, the quantity after, and the account balances after.
    struct NativeInvestmentReversalFacts: View {
        let value: NativeInvestmentReversalPrepared
        let locale: Locale
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                Text(
                    verbatim: hidden
                        ? Localizer(locale: locale)("Investment holding") : value.asset.asset.definition.name)
                LabeledContent {
                    Text(verbatim: hidden ? Localizer(locale: locale)("Amounts are hidden") : value.review.reason)
                } label: {
                    Text.shell("Correction reason")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.investment.reversal.review.reason")
                number("Trade quantity", value.trade.terms.quantity, id: "native.investment.reversal.review.trade")
                number("Quantity after", value.quantityAfter, id: "native.investment.reversal.review.quantityAfter")
            }
            Section {
                ForEach(units, id: \.id) { unit in
                    LabeledContent {
                        balance(unit)
                    } label: {
                        Text(verbatim: hidden ? Localizer(locale: locale)("Account") : account(unit)?.name ?? "")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.investment.reversal.review.balance." + unit.id.rawValue.uuidString)
                }
                Text.shell("The trade leaves the holding and its cash record moves to Trash.").font(.footnote)
            } header: {
                Text.shell("Account balances")
            }
        }

        private var units: [AccountUnit] {
            let ids = Set(value.projection.event.movements.map(\.accountUnit.id))
            return (ledger.book?.units ?? []).filter { ids.contains($0.id) }
        }
        private func account(_ unit: AccountUnit) -> Account? {
            ledger.book?.accounts.first { $0.id == unit.account.id }
        }
        @ViewBuilder private func balance(_ unit: AccountUnit) -> some View {
            let basis = value.projection.balances.first { $0.unit.id == unit.id }?.basis
            if hidden {
                Text.shell("Amounts are hidden")
            } else if case .anchored(let money) = basis {
                Text(verbatim: Localizer(locale: locale).money(money)).monospacedDigit()
            } else {
                Text.shell("Unavailable")
            }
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
    }
#endif
