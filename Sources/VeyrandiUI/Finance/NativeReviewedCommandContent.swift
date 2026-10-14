#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Presents the exact retained payload only while its trusted source is still current.
    struct NativeReviewedCommandContent: View {
        let review: NativeReviewedLedgerCommand
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if ledger.financialRead?.basis == review.basis {
                ForEach(Array(review.command.operations.enumerated()), id: \.offset) { _, operation in
                    content(operation)
                }
            }
        }

        private func debt(_ value: DebtPlan) -> some View {
            Group {
                Text(verbatim: hidden ? String(localized: "Debt", bundle: .module) : value.debt.definition.name)
                money(value.debt.definition.principal)
            }
        }

        @ViewBuilder private func repayment(_ value: ReviewedDebtSettlement) -> some View {
            Text.shell("Record repayment")
            if !hidden { Text(verbatim: value.source.debt.definition.name) }
            money(value.settlement.settlement.amounts.principal)
            money(value.settlement.settlement.amounts.interest)
            money(value.settlement.settlement.amounts.fees)
            date(value.settlement.date)
            event(value.event)
        }

        // The public command is a closed enum; display every retained kind exhaustively.
        // swiftlint:disable:next cyclomatic_complexity
        @ViewBuilder private func content(_ operation: LedgerCommandOperation) -> some View {
            switch operation {
            case .investmentAsset(let value): investmentAsset(value)
            case .investmentHolding(let value): investmentHolding(value)
            case .reviewedInvestmentOpening(let value): opening(value)
            case .reviewedInvestmentTrade(let value): trade(value)
            case .reviewedDebtSettlement(let value): repayment(value)
            case .debt(let value): debt(value)
            case .account(let value): Text(verbatim: value.name)
            case .unit(let value): Text(verbatim: value.currency.code)
            case .opening(let value):
                money(value.amount)
                date(value.date)
            case .event(let value): event(value)
            case .category(let value): Text(verbatim: value.name)
            case .counterparty(let value):
                if !hidden { Text(verbatim: value.name) }
            case .budget(let value):
                Text(verbatim: value.budget.definition.name)
                Text(verbatim: value.budget.definition.currency.code)
                NativeBudgetCycleLabel(cycle: value.schedule.cycle)
                date(value.schedule.anchor); date(value.schedule.horizon.end)
                if let limit = value.schedule.limit { money(limit) }
            case .fundingTarget(let value):
                Text(verbatim: value.name)
                if let target = value.definition.target { money(target) }
            case .goal(let value):
                Text.shell("Goal")
                if let unit = value.account { source(.accountUnit(unit)) }
            case .receivedCashAssignment(let value):
                Text.shell("Assign cash")
                money(value.allocation.assignment.money)
                if let range = value.allocation.period { date(range.start); date(range.end) }
                source(value.allocation.assignment.source)
            case .reviewedFundingUse(let value): fundingUse(value)
            case .trashEvents(let ids):
                Text.shell("Move selected records to Trash")
                ForEach(ledger.book?.events.filter { ids.contains($0.id) } ?? [], id: \.id) { event in
                    NativeTransactionRow(event: event)
                }
            case .restore(let id):
                Text.shell("Restore records")
                ForEach(ledger.book?.trash.first { $0.group.id == id }?.priorEvents ?? [], id: \.id) { event in
                    NativeTransactionRow(event: event)
                }
            }
        }

        @ViewBuilder private func investmentAsset(_ value: InvestmentAsset) -> some View {
            Text.shell("Investment holding")
            if !hidden { Text(verbatim: value.asset.definition.name) }
            if let quote = value.quotes.first(where: { $0.id == value.selectedQuote?.id }) {
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        Text(verbatim: Localizer(locale: locale).capitalAmount(quote.basis.unitPrice)).monospacedDigit()
                    }
                } label: {
                    Text.shell("Selected unit price")
                }
                Text(verbatim: quote.basis.unitPrice.currency.code)
                date(quote.basis.financialDate)
            }
        }

        @ViewBuilder private func investmentHolding(_ value: InvestmentHoldingPlan) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text(
                        verbatim: value.position.basis.quantity.decimalValue.formatted(
                            .number.locale(locale).precision(.fractionLength(0...38))))
                }
            } label: {
                Text.shell("Position quantity")
            }
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text(verbatim: Localizer(locale: locale).ownershipPercent(value.position.basis.ownership))
                }
            } label: {
                Text.shell("Ownership")
            }
            if let cost = value.position.basis.cost { money(cost) } else { Text.shell("Unknown cost basis") }
            Text(verbatim: value.costCurrency.code)
            date(value.position.basis.asOf)
        }

        @ViewBuilder private func fundingUse(_ value: ReviewedFundingUse) -> some View {
            money(value.use.money)
            date(value.cutoff)
            switch value.use.kind {
            case .consumed(let component):
                Text.shell("Consumed funding")
                if let event = ledger.book?.events.first(where: { $0.components.contains { $0.id == component.id } }
                ) {
                    NativeTransactionRow(event: event)
                }
            case .released: Text.shell("Release funding")
            case .reassigned: Text.shell("Reassign funding")
            }
        }

        @ViewBuilder private func event(_ value: LedgerEvent) -> some View {
            NativeTransactionRow(event: value)
            ForEach(value.movements, id: \.id) { movement in
                source(.accountUnit(movement.accountUnit))
                money(movement.amount)
            }
            if !hidden {
                Text.shell(
                    value.content.annotations.excludedFromReports
                        ? "Excluded from reports" : "Included in reports")
            }
        }

        private func money(_ value: Money) -> some View {
            Group {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text(verbatim: Localizer(locale: locale).money(value)).monospacedDigit()
                }
            }
        }

        @ViewBuilder private func date(_ value: FinancialDate) -> some View {
            if let date = NativeFinancialDay.display(value) {
                Text(date, format: .dateTime.year().month().day())
            }
        }

        private func account(_ reference: ScopedReference<AccountUnit>) -> Account? {
            guard let unit = ledger.book?.units.first(where: { $0.id == reference.id }) else { return nil }
            return ledger.book?.accounts.first { $0.id == unit.account.id }
        }

        @ViewBuilder private func source(_ value: FundingSource) -> some View {
            switch value {
            case .pool: Text.shell("Unassigned pool")
            case .accountUnit(let reference):
                if let account = account(reference) { Text(verbatim: account.name) }
                if let unit = ledger.book?.units.first(where: { $0.id == reference.id }) {
                    Text(verbatim: unit.currency.code)
                }
            }
        }
    }

    extension NativeReviewedCommandContent {
        @ViewBuilder private func opening(_ value: ReviewedInvestmentOpening) -> some View {
            Text.shell("Edit investment opening")
            if hidden {
                Text.shell("Amounts are hidden")
            } else {
                Text(verbatim: value.opening.quantity.canonicalString)
                Text(verbatim: Localizer(locale: locale).ownershipPercent(value.opening.ownership))
                if let cost = value.opening.cost {
                    Text(verbatim: Localizer(locale: locale).capitalAmount(cost))
                } else {
                    Text.shell("Unknown cost basis")
                }
            }
            Text(verbatim: value.costCurrency.code)
            date(value.opening.asOf)
            Text.shell("This changes opening facts. It does not record a trade.")
        }

        @ViewBuilder private func trade(_ value: ReviewedInvestmentTrade) -> some View {
            Text.shell(value.trade.terms.side == .buy ? "Buy" : "Sell")
            let asset = ledger.financialRead?.ledger.capital.assets.first {
                $0.asset.id == value.source.position.asset.id
            }
            if let asset {
                if !hidden { Text(verbatim: asset.asset.definition.name) }
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        Text(verbatim: value.trade.terms.quantity.canonicalString)
                    }
                } label: {
                    Text.shell("Trade quantity")
                }
                money(value.trade.terms.gross); money(value.trade.terms.fees)
                date(value.trade.terms.date)
                event(value.event)
            }
        }

    }
#endif
