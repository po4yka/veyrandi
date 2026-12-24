import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacEntryRecovery: View {
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden
    let ledger: MacLedger
    let entry: NativeReviewedLedgerCommand

    var body: some View {
        VStack(spacing: 12) {
            Text("Check the previous save").font(Font.allo(.body, weight: .medium))
            Text(entry.preparedAt, format: .dateTime.day().month().year().hour().minute())
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(entry.command.operations.indices, id: \.self) { index in
                        if hidden {
                            Text("Amounts hidden")
                        } else {
                            operation(index)
                        }
                    }
                }
            }
            if ledger.retentionUnknown || ledger.recoveryFailed {
                Text("Could not confirm the save. Check the book and try again.")
            }
            HStack {
                Button("Discard if unsaved") { resolve(discard: true) }
                Button("Retry original save") { resolve(discard: false) }
                    .buttonStyle(.borderedProminent)
                    .disabled(entry.basis.accessRevision != ledger.read?.basis.accessRevision)
            }
            .disabled(ledger.changingBook)
        }
        .padding()
    }

    private func resolve(discard: Bool) {
        Task {
            _ = await ledger.resolveEntry(entry, discard: discard)
        }
    }

    @ViewBuilder private func operation(_ index: Int) -> some View {
        switch entry.command.operations[index] {
        case .account(let account): Text(verbatim: account.name)
        case .opening(let opening): MacMoneyText(money: opening.amount)
        case .event(let event):
            if let note = event.content.annotations.note { Text(verbatim: note).lineLimit(3) }
            ForEach(event.components, id: \.id) { component in
                MacMoneyText(money: component.amount)
            }
        case .trashEvents(let records, let snapshots):
            LabeledContent("Move to Trash", value: (records.count + snapshots.count).formatted(.number.locale(locale)))
        case .repeatingPayment(let plan):
            Text(verbatim: plan.rule.name)
            if plan.payment.direction == .receivable { Text("Income") }
            if let terms = plan.currentTerms {
                MacFinancialDateText(day: terms.recurrence.terms.effective.start)
                MacMoneyText(money: terms.amount)
            }
        case .restore: Text("Restore")
        default: planning(entry.command.operations[index])
        }
    }

    @ViewBuilder private func planning(_ item: LedgerCommandOperation) -> some View {
        switch item {
        case .budget(let plan):
            Text(verbatim: plan.budget.definition.name)
            if !plan.budget.metadata.state.isActive { Text("Archived") }
            if let amount = plan.schedule.limit { MacMoneyText(money: amount) }
        case .reviewedFundingUse(let review):
            if case .released = review.use.kind { Text("Free up money set aside") } else { Text("Use money set aside") }
            MacMoneyText(money: review.use.money)
        case .reviewedFundingProposal(let review):
            Text("Distribute available money")
            ForEach(review.allocations, id: \.id) { allocation in
                if let target = ledger.read?.ledger.planning.targets.first(where: { $0.id == allocation.target.id }) {
                    Text(verbatim: target.name)
                }
                MacMoneyText(money: allocation.assignment.money)
            }
        case .reviewedFundingMove(let review):
            Text("Move money set aside")
            MacMoneyText(money: review.use.money)
        default: funding(item)
        }
    }

    @ViewBuilder private func funding(_ item: LedgerCommandOperation) -> some View {
        switch item {
        case .fundingTarget(let target):
            Text(verbatim: target.name)
            if let amount = target.definition.target { MacMoneyText(money: amount) }
        case .receivedCashAssignment(let review):
            let id = review.allocation.target.id
            if let target = ledger.read?.ledger.planning.targets.first(where: { $0.id == id }) {
                Text(verbatim: target.name)
            }
            Text("Set aside money")
            MacFinancialDateText(day: review.cutoff)
            MacMoneyText(money: review.allocation.assignment.money)
        case .reviewedGoalRelease(let review):
            Text("Free up money")
            MacFinancialDateText(day: review.cutoff)
            MacMoneyText(money: review.use.money)
            if let reason = review.use.reason { Text(verbatim: reason) }
        case .reviewedSubscription(let review):
            Text(verbatim: review.plan.subscription.name)
            Text(NativeSubscriptionStatus.state(review.plan, on: review.cutoff).macLabel)
            MacFinancialDateText(day: review.cutoff)
        default: capital(item)
        }
    }

    @ViewBuilder private func capital(_ item: LedgerCommandOperation) -> some View {
        switch item {
        case .debt(let plan):
            Text(verbatim: plan.debt.definition.name)
            MacFinancialDateText(day: plan.opened)
            MacMoneyText(money: plan.debt.definition.principal)
        case .reviewedDebtSettlement(let review):
            Text(verbatim: review.source.debt.definition.name)
            MacFinancialDateText(day: review.settlement.date)
            MacSettlementAmounts(amounts: review.settlement.settlement.amounts)
        case .noncashPosition(let item):
            Text(verbatim: item.definition.name)
            if !item.metadata.state.isActive { Text("Archived") }
            if let last = item.valuations.last {
                MacFinancialDateText(day: last.date)
                MacMoneyText(money: last.value)
            }
        default: investment(item)
        }
    }

    @ViewBuilder private func investment(_ item: LedgerCommandOperation) -> some View {
        switch item {
        case .investmentAsset(let asset):
            Text(verbatim: asset.asset.definition.name)
            if let quote = asset.quotes.first(where: { $0.id == asset.selectedQuote?.id }) {
                MacFinancialDateText(day: quote.basis.financialDate)
                MacMoneyText(money: quote.basis.unitPrice)
            }
        case .investmentHolding(let holding):
            MacFinancialDateText(day: holding.position.basis.asOf)
            LabeledContent("Quantity", value: holding.position.basis.quantity.macQuantity(locale))
        case .reviewedInvestmentTrade(let review):
            MacTradeSummary(trade: review.trade)
        case .reviewedInvestmentReversal(let review):
            Text("Reverse trade")
            if let trade = review.source.records.trades.first(where: { $0.id == review.trade }) {
                MacTradeSummary(trade: trade)
            }
            Text(verbatim: review.reason)
        default: EmptyView()
        }
    }
}
