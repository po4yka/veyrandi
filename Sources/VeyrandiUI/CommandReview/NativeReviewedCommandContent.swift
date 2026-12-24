#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeReviewedCommandContent: View {
        let review: NativeReviewedLedgerCommand
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.locale) var locale
        @Environment(\.amountsHidden) var hidden
        @Environment(ShellState.self) var shell

        var body: some View {
            if ledger.financialRead?.basis == review.basis {
                ForEach(Array(review.command.operations.enumerated()), id: \.offset) { _, operation in
                    content(operation)
                }
            }
        }

        func debt(_ value: DebtPlan) -> some View {
            Group {
                Text(verbatim: NativeNameMask.name(value.debt.definition.name, hidden: hidden))
                money(value.debt.definition.principal)
            }
        }

        @ViewBuilder func debtChange(_ value: ReviewedDebtSettlementChange) -> some View {
            switch value.change {
            case .waiver(let dated):
                Text.shell("Waive amount")
                if !hidden { Text(verbatim: value.source.debt.definition.name) }
                money(dated.settlement.amounts.principal)
                money(dated.settlement.amounts.interest)
                money(dated.settlement.amounts.fees)
                date(dated.date)
            case .reversal:
                Text.shell("Reverse entry")
                if !hidden { Text(verbatim: value.source.debt.definition.name) }
            }
            if !hidden { Text(verbatim: value.reason) }
        }

        @ViewBuilder func repayment(_ value: ReviewedDebtSettlement) -> some View {
            Text.shell("Record repayment")
            if !hidden { Text(verbatim: value.source.debt.definition.name) }
            money(value.settlement.settlement.amounts.principal)
            money(value.settlement.settlement.amounts.interest)
            money(value.settlement.settlement.amounts.fees)
            date(value.settlement.date)
            event(value.event)
        }

        @ViewBuilder func capitalRecord(_ operation: LedgerCommandOperation) -> some View {
            if case .noncashPosition(let value) = operation {
                NativeNoncashFacts(value: value, locale: locale)
            } else if case .capitalSnapshot(let value) = operation {
                NativeCapitalSnapshotRow(snapshot: value, stale: false)
            }
        }

        @ViewBuilder func content(_ operation: LedgerCommandOperation) -> some View {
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

        @ViewBuilder func investmentContent(_ operation: LedgerCommandOperation) -> some View {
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

        @ViewBuilder func planningContent(_ operation: LedgerCommandOperation) -> some View {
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

        @ViewBuilder func fundingContent(_ operation: LedgerCommandOperation) -> some View {
            switch operation {
            case .receivedCashAssignment(let value):
                Text.shell("Set aside")
                money(value.allocation.assignment.money)
                if let range = value.allocation.period { date(range.start); date(range.end) }
                source(value.allocation.assignment.source)
            case .reviewedFundingUse(let value): fundingUse(value.use, cutoff: value.cutoff)
            case .reviewedPlanFundingUse(let value): fundingUse(value.use, cutoff: value.cutoff)
            case .reviewedFundingProposal(let value):
                Text.shell("Set aside")
                ForEach(value.allocations, id: \.id) { allocation in
                    money(allocation.assignment.money)
                }
            case .reviewedFundingMove(let value):
                Text.shell("Move money set aside")
                money(value.use.money)
                date(value.cutoff)
            case .reviewedGoalRelease(let value):
                Text.shell("Free up goal money")
                money(value.use.money)
                date(value.cutoff)
            default: EmptyView()
            }
        }

        func records(_ events: [LedgerEvent]) -> some View {
            ForEach(events, id: \.id) { event in
                NativeTransactionRow(event: event)
            }
        }

        @ViewBuilder func budgetFacts(_ value: BudgetPlan) -> some View {
            name(value.budget.definition.name)
            Text(verbatim: value.budget.definition.currency.code)
            NativeBudgetCycleLabel(cycle: value.schedule.cycle)
            date(value.schedule.anchor); date(value.schedule.horizon.end)
            if let limit = value.schedule.limit { money(limit) }
        }

        @ViewBuilder func fundingTarget(_ value: FundingTarget) -> some View {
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

        @ViewBuilder func investmentAsset(_ value: InvestmentAsset) -> some View {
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
        var metadataContext: Result<NativeInvestmentMetadataPrepared?, any Error> {
            guard let read = ledger.financialRead else { return .failure(DomainValidationError.conflict) }
            return Result { try NativeInvestmentRetainedPreparation.metadata(review, read: read) }
        }

        @ViewBuilder func assetQuoteFacts(_ value: InvestmentAsset) -> some View {
            Text.shell("Investment holding")
            Text(verbatim: NativeNameMask.name(value.asset.definition.name, hidden: hidden))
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
        @ViewBuilder func recordContent(_ operation: LedgerCommandOperation) -> some View {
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
            default: trashContent(operation)
            }
        }

        @ViewBuilder func trashContent(_ operation: LedgerCommandOperation) -> some View {
            switch operation {
            case .trashEvents(let ids, let snapshots):
                Text.shell("Move selected records to Trash")
                records(ledger.book?.events.filter { ids.contains($0.id) } ?? [])
                NativeTrashSnapshots(values: ledger.book?.capital.snapshots.filter { snapshots.contains($0.id) } ?? [])
            case .restore(let id):
                Text.shell("Restore records")
                if let entry = ledger.book?.trash.first(where: { $0.group.id == id }) {
                    records(entry.priorEvents)
                    NativeTrashSnapshots(values: entry.snapshots)
                }
            default: EmptyView()
            }
        }
    }
#endif
