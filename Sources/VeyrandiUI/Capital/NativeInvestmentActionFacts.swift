#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The reviewed effect of one corporate action: quantity and basis before and after, and the cash it moves.
    struct NativeInvestmentActionFacts: View {
        let value: NativeInvestmentActionPrepared
        let locale: Locale
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                Text(
                    verbatim: hidden
                        ? Localizer(locale: locale)("Investment holding") : value.review.asset.asset.definition.name)
                if let date = NativeFinancialDay.display(value.review.action.date) {
                    LabeledContent {
                        Text(date, format: .dateTime.day().month().year())
                    } label: {
                        Text.shell("Date")
                    }
                }
                if let reason = value.review.reason {
                    LabeledContent {
                        Text(verbatim: hidden ? Localizer(locale: locale)("Amounts are hidden") : reason)
                    } label: {
                        Text.shell("Correction reason")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.investment.action.review.reason")
                }
                number("Quantity before", value.quantityBefore, id: "native.investment.action.review.quantityBefore")
                number("Quantity after", value.quantityAfter, id: "native.investment.action.review.quantityAfter")
                basis("Cost basis before", value.basisBefore, id: "native.investment.action.review.basisBefore")
                basis("Cost basis after", value.basisAfter, id: "native.investment.action.review.basisAfter")
            }
            cash
        }

        @ViewBuilder private var cash: some View {
            if let event = value.review.event {
                Section {
                    ForEach(event.movements, id: \.id) { movement in
                        LabeledContent {
                            amount(movement.amount)
                        } label: {
                            Text.shell("Distribution amount")
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("native.investment.action.review.cash")
                        LabeledContent {
                            amount(balance(movement.accountUnit.id))
                        } label: {
                            Text(verbatim: hidden ? Localizer(locale: locale)("Account") : account(movement) ?? "")
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("native.investment.action.review.balance")
                    }
                } header: {
                    Text.shell("Account balances")
                }
            } else {
                Text.shell("Account balances stay unchanged.").font(.footnote)
            }
        }

        private func balance(_ unit: EntityID<AccountUnit>) -> Money? {
            if case .anchored(let money) = value.projection.balances.first(where: { $0.unit.id == unit })?.basis {
                return money
            }
            return nil
        }
        private func account(_ movement: AccountMovement) -> String? {
            guard let unit = ledger.book?.units.first(where: { $0.id == movement.accountUnit.id }) else { return nil }
            return ledger.book?.accounts.first { $0.id == unit.account.id }?.name
        }
        @ViewBuilder private func amount(_ money: Money?) -> some View {
            if hidden {
                Text.shell("Amounts are hidden")
            } else if let money {
                Text(verbatim: Localizer(locale: locale).money(money)).monospacedDigit()
            } else {
                Text.shell("Unavailable")
            }
        }
        private func basis(_ title: LocalizedStringKey, _ quantity: ExactQuantity?, id: String) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if let quantity, let money = OverviewPresentation.money(quantity) {
                    OverviewAmount(money: money, estimated: OverviewPresentation.wasRounded(quantity))
                } else {
                    Text.shell("Unknown cost basis")
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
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

    /// The accepted corporate actions of one holding, newest first, each with its own reason.
    struct NativeInvestmentActionHistory: View {
        let source: InvestmentHoldingPlan
        let asset: InvestmentAsset
        let locale: Locale
        let reverse: (CorporateAction) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden

        private var actions: [CorporateAction] {
            let position = ScopedReference<AssetPosition>(
                spaceID: source.position.metadata.spaceID, id: source.position.id)
            return asset.actions.filter { $0.applies(to: position) }.sorted { $0.date > $1.date }
        }

        @ViewBuilder var body: some View {
            if !actions.isEmpty {
                Section {
                    ForEach(actions, id: \.id) { action in
                        VStack(alignment: .leading, spacing: 4) {
                            title(action).font(.body.weight(.semibold))
                            if hidden {
                                Text.shell("Amounts are hidden")
                            } else {
                                detail(action).monospacedDigit()
                            }
                            if !action.metadata.state.hasFinancialEffect {
                                Text.shell("Reversed").font(.subheadline.weight(.semibold))
                            }
                            if !hidden, let reason = reason(of: action) {
                                Text(verbatim: reason).font(.subheadline)
                            }
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("native.investment.action.\(action.id.rawValue.uuidString)")
                        if action.metadata.state.hasFinancialEffect, action.kind.isReversible {
                            Button(role: .destructive) {
                                reverse(action)
                            } label: {
                                Text.shell("Reverse action").frame(minHeight: 44)
                            }
                            .disabled(!source.position.metadata.state.isActive || ledger.isSaving || ledger.isLoading)
                            .accessibilityIdentifier(
                                "native.investment.action.reverse." + action.id.rawValue.uuidString)
                        }
                    }
                } header: {
                    Text.shell("Corporate actions")
                }
            }
        }

        @ViewBuilder private func title(_ action: CorporateAction) -> some View {
            let date =
                NativeFinancialDay.display(action.date)?.formatted(
                    .dateTime.day().month().year().locale(locale)) ?? ""
            switch action.kind {
            case .split: Text.shell("\(date) · Stock split")
            case .quantityAdjustment: Text.shell("\(date) · Quantity correction")
            default: Text.shell("\(date) · Distribution")
            }
        }
        private func quantity(_ value: ExactDecimal) -> String {
            value.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...38)))
        }
        @ViewBuilder private func detail(_ action: CorporateAction) -> some View {
            switch action.kind {
            case .split(let ratio): Text(verbatim: "× " + quantity(ratio))
            case .quantityAdjustment(_, let increase, let value):
                Text(verbatim: (increase ? "+" : "−") + quantity(value))
            case .positionDistribution(_, let amount, _):
                Text(verbatim: Localizer(locale: locale).money(amount))
            case .distribution(let perUnit): Text(verbatim: Localizer(locale: locale).money(perUnit))
            case .conversion(_, let ratio): Text(verbatim: "× " + quantity(ratio))
            }
        }
        private func reason(of action: CorporateAction) -> String? {
            ledger.book?.journal.last { record in
                record.command.operations.contains { operation in
                    switch operation {
                    case .reviewedInvestmentAction(let review): review.action.id == action.id
                    // A reversed action shows the reason of its reversal.
                    case .reviewedInvestmentActionReversal(let review): review.action == action.id
                    default: false
                    }
                }
            }?.command.reason
        }
    }
#endif
