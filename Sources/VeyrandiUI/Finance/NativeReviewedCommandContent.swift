#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeReviewedCommandContent: View {
        let review: NativeReviewedLedgerCommand
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(ShellState.self) private var shell

        var body: some View {
            if ledger.financialRead?.basis == review.basis {
                ForEach(Array(review.command.operations.enumerated()), id: \.offset) { _, operation in
                    content(operation)
                }
            }
        }

        private func debt(_ value: DebtPlan) -> some View {
            Group {
                Text(verbatim: hidden ? Localizer(locale: locale)("Debt") : value.debt.definition.name)
                money(value.debt.definition.principal)
            }
        }

        @ViewBuilder private func debtChange(_ value: ReviewedDebtSettlementChange) -> some View {
            switch value.change {
            case .waiver(let dated):
                Text.shell("Waive amount")
                if !hidden { Text(verbatim: value.source.debt.definition.name) }
                money(dated.settlement.amounts.principal)
                money(dated.settlement.amounts.interest)
                money(dated.settlement.amounts.fees)
                date(dated.date)
            case .reversal:
                Text.shell("Reverse settlement")
                if !hidden { Text(verbatim: value.source.debt.definition.name) }
            }
            if !hidden { Text(verbatim: value.reason) }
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

        @ViewBuilder private func capitalRecord(_ operation: LedgerCommandOperation) -> some View {
            if case .noncashPosition(let value) = operation {
                NativeNoncashFacts(value: value, locale: locale)
            } else if case .capitalSnapshot(let value) = operation {
                NativeCapitalSnapshotRow(snapshot: value, stale: false)
            }
        }

        @ViewBuilder private func content(_ operation: LedgerCommandOperation) -> some View {
            switch operation {
            case .investmentAsset, .investmentHolding, .noncashPosition, .capitalSnapshot, .reviewedInvestmentOpening,
                .reviewedInvestmentTrade, .reviewedInvestmentReversal, .reviewedInvestmentAction,
                .reviewedInvestmentActionReversal:
                investmentContent(operation)
            case .category, .tag, .place, .rule, .template, .counterparty, .reorderCategories, .reorderAccounts:
                NativeCatalogCommandContent(operation: operation)
            case .reviewedSubscription, .budget, .repeatingPayment, .fundingTarget, .goal, .receivedCashAssignment,
                .reviewedFundingUse, .reviewedPlanFundingUse, .reviewedFundingProposal, .reviewedFundingMove,
                .reviewedGoalRelease:
                planningContent(operation)
            default: recordContent(operation)
            }
        }

        @ViewBuilder private func investmentContent(_ operation: LedgerCommandOperation) -> some View {
            switch operation {
            case .investmentAsset(let value): investmentAsset(value)
            case .investmentHolding(let value): investmentHolding(value)
            case .noncashPosition, .capitalSnapshot: capitalRecord(operation)
            case .reviewedInvestmentOpening: opening()
            case .reviewedInvestmentTrade: trade()
            case .reviewedInvestmentReversal: reversal()
            case .reviewedInvestmentAction, .reviewedInvestmentActionReversal: investmentAction(operation)
            default: EmptyView()
            }
        }

        @ViewBuilder private func recordContent(_ operation: LedgerCommandOperation) -> some View {
            switch operation {
            case .reviewedDebtSettlement(let value): repayment(value)
            case .reviewedDebtSettlementChange(let value): debtChange(value)
            case .debt(let value): debt(value)
            case .account(let value): name(value.name)
            case .unit(let value): Text(verbatim: value.currency.code)
            case .opening(let value):
                money(value.amount)
                date(value.date)
            case .reconciliation(let record):
                Text.shell("Reconciliation")
                date(record.cutoff)
                money(record.statement)
            case .event(let value): event(value)
            case .trashEvents(let ids):
                Text.shell("Move selected records to Trash")
                records(ledger.book?.events.filter { ids.contains($0.id) } ?? [])
            case .restore(let id):
                Text.shell("Restore records")
                records(ledger.book?.trash.first { $0.group.id == id }?.priorEvents ?? [])
            default: EmptyView()
            }
        }

        @ViewBuilder private func planningContent(_ operation: LedgerCommandOperation) -> some View {
            switch operation {
            case .reviewedSubscription(let value): subscription(value)
            case .budget(let value): budgetFacts(value)
            case .repeatingPayment(let value): name(value.rule.name)
            case .fundingTarget(let value): fundingTarget(value)
            case .goal(let value):
                Text.shell("Goal")
                if let unit = value.account { source(.accountUnit(unit)) }
            default: fundingContent(operation)
            }
        }

        @ViewBuilder private func fundingContent(_ operation: LedgerCommandOperation) -> some View {
            switch operation {
            case .receivedCashAssignment(let value):
                Text.shell("Assign cash")
                money(value.allocation.assignment.money)
                if let range = value.allocation.period { date(range.start); date(range.end) }
                source(value.allocation.assignment.source)
            case .reviewedFundingUse(let value): fundingUse(value.use, cutoff: value.cutoff)
            case .reviewedPlanFundingUse(let value): fundingUse(value.use, cutoff: value.cutoff)
            case .reviewedFundingProposal(let value):
                Text.shell("Assign cash")
                ForEach(value.allocations, id: \.id) { allocation in
                    money(allocation.assignment.money)
                }
            case .reviewedFundingMove(let value):
                Text.shell("Reassign funding")
                money(value.use.money)
                date(value.cutoff)
            case .reviewedGoalRelease(let value):
                Text.shell("Release goal money")
                money(value.use.money)
                date(value.cutoff)
            default: EmptyView()
            }
        }

        private func records(_ events: [LedgerEvent]) -> some View {
            ForEach(events, id: \.id) { event in
                NativeTransactionRow(event: event)
            }
        }

        @ViewBuilder private func budgetFacts(_ value: BudgetPlan) -> some View {
            name(value.budget.definition.name)
            Text(verbatim: value.budget.definition.currency.code)
            NativeBudgetCycleLabel(cycle: value.schedule.cycle)
            date(value.schedule.anchor); date(value.schedule.horizon.end)
            if let limit = value.schedule.limit { money(limit) }
        }

        @ViewBuilder private func fundingTarget(_ value: FundingTarget) -> some View {
            LabeledContent {
                name(value.name)
            } label: {
                Text.shell("Name")
            }
            if let target = value.definition.target {
                LabeledContent {
                    money(target)
                } label: {
                    Text.shell("Target amount")
                }
            }
        }

        @ViewBuilder private func investmentAsset(_ value: InvestmentAsset) -> some View {
            switch metadataContext {
            case .success(let prepared):
                if let prepared {
                    NativeInvestmentMetadataFacts(
                        value: prepared, locale: locale, spaceName: shell.capturedSpace.name, accepted: false)
                } else {
                    retainedQuote(value)
                }
            case .failure: Text.shell("Unavailable")
            }
        }
        private var metadataContext: Result<NativeInvestmentMetadataPrepared?, any Error> {
            guard let read = ledger.financialRead else { return .failure(DomainValidationError.conflict) }
            return Result { try NativeInvestmentRetainedPreparation.metadata(review, read: read) }
        }

        @ViewBuilder private func assetQuoteFacts(_ value: InvestmentAsset) -> some View {
            Text.shell("Investment holding")
            if !hidden { Text(verbatim: value.asset.definition.name) }
            if let target = value.allocationTarget {
                LabeledContent {
                    Text(verbatim: NativePortfolioText.percent(target, locale: locale)).monospacedDigit()
                        .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Allocation target")
                }
            }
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

    }

    extension NativeReviewedCommandContent {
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
            if let cost = value.position.basis.cost { capitalMoney(cost) } else { Text.shell("Unknown cost basis") }
            Text(verbatim: value.costCurrency.code)
            date(value.position.basis.asOf)
        }

        @ViewBuilder private func fundingUse(_ use: FundingUse, cutoff: FinancialDate) -> some View {
            money(use.money)
            date(cutoff)
            switch use.kind {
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
                if let account = account(reference) { name(account.name) }
                if let unit = ledger.book?.units.first(where: { $0.id == reference.id }) {
                    Text(verbatim: unit.currency.code)
                }
            }
        }
    }

    extension NativeReviewedCommandContent {
        @ViewBuilder private func retainedQuote(_ value: InvestmentAsset) -> some View {
            if let read = ledger.financialRead {
                switch Result(catching: { try NativeInvestmentRetainedPreparation.price(review, read: read) }) {
                case .success(let prepared):
                    if let prepared {
                        Text.shell("Investment holding")
                        name(prepared.original.asset.definition.name)
                        NativeInvestmentPriceComparison(prepared: prepared, locale: locale)
                    } else {
                        assetQuoteFacts(value)
                    }
                case .failure: Text.shell("Unavailable")
                }
            } else {
                Text.shell("Unavailable")
            }
        }

        @ViewBuilder private func name(_ value: String) -> some View {
            if hidden { Text.shell("Amounts are hidden") } else { Text(verbatim: value) }
        }
        @ViewBuilder private func capitalMoney(_ value: Money) -> some View {
            if hidden {
                Text.shell("Amounts are hidden")
            } else {
                Text(verbatim: Localizer(locale: locale).capitalAmount(value)).monospacedDigit()
            }
        }

        private var recoveredOpening: NativeInvestmentOpeningPrepared? {
            guard let read = ledger.financialRead else { return nil }
            return try? NativeInvestmentRetainedPreparation.opening(review, read: read)
        }
        private var recoveredTrade: NativeInvestmentTradePrepared? {
            guard let read = ledger.financialRead else { return nil }
            return try? NativeInvestmentRetainedPreparation.trade(review, read: read)
        }
        @ViewBuilder private func opening() -> some View {
            if let value = recoveredOpening {
                NativeInvestmentOpeningFacts(
                    value: value,
                    originalAccount: value.review.source.position.account.flatMap { reference in
                        ledger.book?.accounts.first { $0.id == reference.id }
                    }, locale: locale, spaceName: shell.capturedSpace.name)
            } else {
                Text.shell("Unavailable")
            }
        }
        private var recoveredReversal: NativeInvestmentReversalPrepared? {
            guard let read = ledger.financialRead else { return nil }
            return try? NativeInvestmentReversalPreparation.retained(review, read: read)
        }
        @ViewBuilder private func investmentAction(_ operation: LedgerCommandOperation) -> some View {
            if case .reviewedInvestmentActionReversal = operation { actionReversal() } else { recordedAction() }
        }
        @ViewBuilder private func recordedAction() -> some View {
            if let read = ledger.financialRead,
                let value = try? NativeInvestmentActionPreparation.retained(review, read: read)
            {
                NativeInvestmentActionFacts(value: value, locale: locale)
            } else {
                Text.shell("Unavailable")
            }
        }
        @ViewBuilder private func actionReversal() -> some View {
            if let read = ledger.financialRead,
                let value = try? NativeActionReversalPreparation.retained(review, read: read)
            {
                NativeActionReversalFacts(value: value, locale: locale)
            } else {
                Text.shell("Unavailable")
            }
        }
        @ViewBuilder private func reversal() -> some View {
            if let value = recoveredReversal {
                NativeInvestmentReversalFacts(value: value, locale: locale)
            } else {
                Text.shell("Unavailable")
            }
        }
        @ViewBuilder private func trade() -> some View {
            if let value = recoveredTrade {
                NativeInvestmentTradeFacts(value: value, locale: locale, spaceName: shell.capturedSpace.name)
            } else {
                Text.shell("Unavailable")
            }
        }
    }

    extension NativeReviewedCommandContent {
        @ViewBuilder private func subscription(_ value: ReviewedSubscriptionOwner) -> some View {
            if let read = ledger.financialRead, read.basis == value.basis {
                if let original = value.original {
                    Text.shell("Original subscription")
                    NativeSubscriptionFacts(
                        plan: original, scope: "native.subscription.original",
                        calculation: try? NativeSubscriptionPreparation.evaluate(
                            original, read: read, cutoff: value.cutoff))
                }
                NativeSubscriptionReviewClock(review: value)
                Text.shell("Proposed subscription")
                NativeSubscriptionFacts(
                    plan: value.plan, scope: "native.subscription.proposed",
                    calculation: try? NativeSubscriptionPreparation.evaluate(
                        value.plan, read: read, cutoff: value.cutoff))
            }
        }
    }
#endif
