#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeActionReversalFacts: View {
        let value: NativeActionReversalPrepared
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
                        .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Correction reason")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.investment.reversal.review.reason")
                LabeledContent {
                    title.foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Corporate action")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.investment.reversal.review.action")
                number("Quantity before", value.quantityBefore, id: "native.investment.reversal.review.quantityBefore")
                number("Quantity after", value.quantityAfter, id: "native.investment.reversal.review.quantityAfter")
                Text.shell("The action stays in history without an effect.").font(Font.allo(.footnote))
            }
            if !units.isEmpty {
                Section {
                    ForEach(units, id: \.id) { unit in
                        LabeledContent {
                            balance(unit)
                        } label: {
                            Text(verbatim: NativeNameMask.name(account(unit)?.name ?? "", hidden: hidden))
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier(
                            "native.investment.reversal.review.balance." + unit.id.rawValue.uuidString)
                    }
                    Text.shell("The cash record of the distribution moves to Trash.").font(Font.allo(.footnote))
                } header: {
                    Text.shell("Account balances")
                }
            }
        }

        @ViewBuilder private var title: some View {
            let action = value.projection.action
            let date =
                NativeFinancialDay.display(action.date)?.formatted(.dateTime.day().month().year().shown(in: locale))
                ?? ""
            switch action.kind {
            case .split: Text.shell("\(date) · Stock split")
            case .quantityAdjustment: Text.shell("\(date) · Quantity correction")
            default: Text.shell("\(date) · Distribution")
            }
        }
        private var units: [AccountUnit] {
            let ids = Set(value.projection.event?.movements.map(\.accountUnit.id) ?? [])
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
