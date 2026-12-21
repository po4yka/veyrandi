import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacBudgetDetail: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let plan: BudgetPlan
    let evaluation: NativeBudgetEvaluation
    let today: FinancialDate
    let edit: () -> Void
    let close: () -> Void
    @Environment(\.amountsHidden) private var hidden
    @State private var selected: EntityID<BudgetPeriod>?
    @State private var removal: NativeBudgetRemovalPrepared?
    @State private var issue: LocalizedStringKey?

    private var periods: [BudgetPeriod] {
        plan.periods.filter { $0.metadata.state.isActive }.sorted {
            $0.definition.dates.start < $1.definition.dates.start
        }
    }

    private var current: BudgetPeriod? {
        let items = periods
        return items.first { $0.id == selected } ?? items.first { $0.definition.dates.contains(today) }
            ?? items.first { $0.definition.dates.start > today } ?? items.last
    }

    var body: some View {
        if let period = current {
            VStack(alignment: .leading, spacing: 4) {
                Text("Period").foregroundStyle(.secondary).accessibilityHidden(true)
                Picker("Period", selection: Binding(get: { period.id }, set: { selected = $0 })) {
                    ForEach(periods, id: \.id) { item in
                        HStack {
                            MacFinancialDateText(day: item.definition.dates.start)
                            Text(verbatim: "–")
                            MacFinancialDateText(day: item.definition.dates.end)
                        }.tag(item.id)
                    }
                }.labelsHidden().fixedSize()
            }
            figures(period)
            if !hidden, removal == nil {
                if plan.hasEnvelopes {
                    VStack(alignment: .leading, spacing: 12) {
                        MacBudgetEnvelopes(ledger: ledger, read: read, plan: plan, period: period, today: today)
                    }.id(period.id)
                } else if let run = evaluation.funding,
                    let source = NativeCashBudgetFunding.sources(in: read.ledger)
                        .first(where: { $0.plan.budget.id == plan.budget.id })
                {
                    VStack(alignment: .leading, spacing: 12) {
                        MacBudgetCash(ledger: ledger, read: read, budget: source, period: period, run: run)
                    }.id(period.id)
                }
            }
        }
        if !hidden {
            if let removal {
                Text("Recorded payments stay in the book.")
                MacPlanConfirmation(
                    ledger: ledger, read: read, command: removal.prepared.command,
                    back: { self.removal = nil }, finish: close)
            } else {
                Button("Edit", action: edit).disabled(!ledger.canSave)
                Button("Archive budget", role: .destructive) { archive() }.disabled(!ledger.canSave)
                if let issue { Text(issue) }
            }
        }
    }

    @ViewBuilder private func figures(_ period: BudgetPeriod) -> some View {
        if let result = evaluation.calculation.value?.first(where: { $0.period == period.id }) {
            if let limit = plan.schedule.limit {
                LabeledContent("Limit") {
                    LumenMoneyText(money: limit, size: .row).accessibilityIdentifier("budgetLimit")
                }
            }
            LabeledContent("Spending") {
                LumenMoneyText(
                    money: result.spending.quantizedMoney?.money, size: .row,
                    estimated: !result.convertedSpendingDays.isEmpty)
            }
            LabeledContent("Remaining") {
                LumenMoneyText(
                    money: result.remaining?.quantizedMoney?.money, size: .row, estimated: result.balanceUsesConversion)
            }
            if let carry = result.carry {
                LabeledContent("Rollover") {
                    LumenMoneyText(
                        money: carry.quantizedMoney?.money, size: .row, estimated: result.carryUsesConversion)
                }
            }
            if !result.isComplete { Text("Some values are unavailable.") }
        } else {
            Text("Some values are unavailable.")
        }
    }

    private func archive() {
        guard let session = ledger.session, session.financialRead?.basis == read.basis else { return }
        do {
            removal = try NativeBudgetRemoval.prepareRemove(
                budgetID: plan.budget.id, original: plan, read: read,
                deviceID: session.deviceID, operationID: UUID(), at: Date())
            issue = nil
        } catch NativeBudgetRemoval.Refusal.reservedCash {
            issue = "Release or move the reserved cash first."
        } catch { issue = "The book changed. Reopen the editor." }
    }
}

private struct MacBudgetEnvelopes: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let plan: BudgetPlan
    let period: BudgetPeriod
    let today: FinancialDate
    @Environment(\.locale) private var locale
    @State private var destination: NativeBudgetEnvelopeFigures?
    @State private var source: EntityID<BudgetRule>?
    @State private var amount = ""
    @State private var review: NativeBudgetCoverPrepared?
    @State private var issue: Text?

    var body: some View {
        if let figures = NativeBudgetEnvelopeAnalysis.envelopesIfAvailable(
            plan, period: period, read: read,
            cutoff: today, rates: ledger.currencies?.activeRates ?? [])
        {
            if let destination {
                move(to: destination, among: figures)
            } else {
                ForEach(figures, id: \.ruleID) { item in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(verbatim: item.name).font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(
                            .isHeader
                        )
                        .accessibilityIdentifier("budgetEnvelopeName")
                        LabeledContent("Limit") { LumenMoneyText(money: item.capacity, size: .row) }
                        LabeledContent("Spending") {
                            LumenMoneyText(money: item.spent, size: .row, estimated: item.isEstimated)
                        }
                        LabeledContent("Remaining") {
                            LumenMoneyText(money: item.remaining, size: .row, estimated: item.isEstimated)
                        }
                        let donors = NativeBudgetCoverPreparation.donors(among: figures, destination: item.ruleID)
                        if let first = donors.first {
                            Button("Move limit here") {
                                destination = item
                                source = first.ruleID
                                amount =
                                    NativeBudgetCoverPreparation.suggestedAmount(item).map {
                                        LocalizedMoneyInput.text($0, locale: locale)
                                    } ?? ""
                                issue = nil
                            }.disabled(!ledger.canSave)
                        }
                    }
                }
            }
        } else {
            Text("Some values are unavailable.")
        }
    }

    private func move(to item: NativeBudgetEnvelopeFigures, among figures: [NativeBudgetEnvelopeFigures]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Move limit").font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
            Text(verbatim: item.name).font(Font.allo(.body, weight: .medium))
            if let review {
                LabeledContent {
                    LumenMoneyText(money: review.sourceAfter, size: .row)
                } label: {
                    Text(verbatim: review.source.name)
                }
                LabeledContent {
                    LumenMoneyText(money: review.destinationAfter, size: .row)
                } label: {
                    Text(verbatim: item.name)
                }
                LabeledContent("Total") { LumenMoneyText(money: review.total, size: .row) }
                MacPlanConfirmation(
                    ledger: ledger, read: read, command: review.prepared.command,
                    back: { self.review = nil }, finish: { destination = nil })
            } else {
                Picker("Source", selection: $source) {
                    let donors = NativeBudgetCoverPreparation.donors(among: figures, destination: item.ruleID)
                    ForEach(donors, id: \.ruleID) { option in
                        Text(verbatim: option.name).tag(Optional(option.ruleID))
                    }
                }
                TextField("Amount", text: $amount)
                if let issue { issue }
                HStack {
                    Button("Cancel") { destination = nil }
                    Button("Review changes") { prepare(item) }.disabled(!ledger.canSave)
                }
            }
        }
    }

    private func prepare(_ item: NativeBudgetEnvelopeFigures) {
        guard let session = ledger.session, session.financialRead?.basis == read.basis else {
            issue = Text("The book changed. Reopen the editor."); return
        }
        guard let source else { issue = Text("Choose a source in Source."); return }
        if let found = MacFormIssue.amount(
            amount, in: Text("Amount"), currency: plan.budget.definition.currency, locale: locale)
        {
            issue = found; return
        }
        do {
            let money = try LocalizedMoneyInput.parse(amount, currency: plan.budget.definition.currency, locale: locale)
            review = try NativeBudgetCoverPreparation.prepare(
                .init(plan: plan, period: period, destination: item.ruleID),
                source: source, amount: money, read: read, deviceID: session.deviceID, at: Date(), cutoff: today,
                rates: ledger.currencies?.activeRates ?? [])
            issue = nil
        } catch DomainValidationError.outOfRange {
            issue = Text("Enter an amount that is not more than the limit left in Amount.")
        } catch { issue = MacFormIssue.failure(error) }
    }
}
