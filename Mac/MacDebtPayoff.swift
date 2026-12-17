import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacDebtPayoff: View {
    let review: MacCapitalReview
    let plan: DebtPlan
    @Environment(\.locale) private var locale
    @State private var budget = ""
    @State private var start = Date()
    @State private var horizon = "120"
    @State private var strategy = RetainedDebtPayoffStrategy.avalanche
    @State private var preview: NativeDebtPayoffPrepared?
    @State private var problem: Text?
    @State private var initialized = false

    var body: some View {
        if review.ready, let preview {
            MacPayoffSchedule(payoff: preview.payoff, book: review.edit.source.ledger)
            LabeledContent("Account balances") { Text("Unchanged") }
            if preview.otherCurrencyDebts > 0 { Text("Debts in other currencies are not in this plan.") }
        } else {
            Section("Repayment plan") {
                Text(verbatim: plan.debt.definition.name)
                LabeledContent("Currency", value: plan.debt.definition.principal.currency.code)
                TextField("Monthly repayment budget", text: $budget).accessibilityIdentifier("payoffBudget")
                TextField("Months ahead", text: $horizon)
                DatePicker("First payment date", selection: $start, displayedComponents: .date)
                Picker("Payment strategy", selection: $strategy) {
                    Text("Highest interest first").tag(RetainedDebtPayoffStrategy.avalanche)
                    Text("Smallest balance first").tag(RetainedDebtPayoffStrategy.snowball)
                    Text("Explicit priority").tag(RetainedDebtPayoffStrategy.priority)
                }
                if let problem { problem.foregroundStyle(Lumen.overspend) }
                Button("Review changes") { prepare() }
                    .disabled(review.stale || budget.isEmpty)
                    .accessibilityIdentifier("reviewPayoff")
            }.onAppear { fill() }
        }
    }

    private func fill() {
        guard !initialized else { return }
        initialized = true
        if let prior = plan.payoff {
            budget = LocalizedMoneyInput.text(prior.budget, locale: locale)
            horizon = String(prior.horizonMonths)
            strategy = prior.strategy
        }
        let today = review.edit.today
        if let first = NativeDebtPayoffDates.firstMonthly(onDayOf: today, after: today) {
            start = MacWorkDraft.date(first) ?? start
        }
    }

    private func prepare() {
        let now = Date()
        problem = nil
        let currency = plan.debt.definition.principal.currency
        if let found = MacFormIssue.amount(
            budget, in: Text("Monthly repayment budget"), currency: currency, locale: locale)
        {
            problem = found; return
        }
        guard let amount = LocalizedMoneyInput.money(budget, currency: currency, locale: locale) else { return }
        guard let months = Int(horizon.trimmingCharacters(in: .whitespaces)),
            (1...NativeDebtPayoffDates.maximumMonths).contains(months)
        else {
            problem = Text("Enter a whole number from 1 to \(NativeDebtPayoffDates.maximumMonths) in Months ahead.")
            return
        }
        guard let first = MacFinancialDateText.localDay(start) else {
            problem = Text("Choose a date in First payment date."); return
        }
        do {
            let result = try NativeDebtPayoffPreparation.prepare(
                .init(
                    debt: plan.debt.id, budget: amount, start: first, horizonMonths: months, strategy: strategy,
                    operationID: UUID()),
                read: review.edit.source, cutoff: review.edit.today, deviceID: review.session.deviceID, at: now)
            preview = result
            review.prepare(at: now) { _, _ in result.command }
        } catch {
            switch error as? NativeDebtPayoffRefusal {
            case .nothingToPlan: problem = Text("There is no open debt to simulate.")
            case .startNotAfterToday: problem = Text("Choose a later date in First payment date.")
            case .budgetBelowMinimums: problem = Text("The budget is below the minimum payment.")
            case .balanceDoesNotDecrease: problem = Text("These payments do not reduce the balance.")
            case .unavailable, nil: problem = MacFormIssue.failure(error)
            }
        }
    }
}

struct MacPayoffSchedule: View {
    let payoff: RetainedDebtPayoff
    let book: LedgerBook

    var body: some View {
        Section("Repayment plan") {
            LabeledContent("Monthly repayment budget") { MacMoneyText(money: payoff.budget) }
            LabeledContent("Payment strategy") {
                switch payoff.strategy {
                case .avalanche: Text("Highest interest first")
                case .snowball: Text("Smallest balance first")
                case .priority: Text("Explicit priority")
                }
            }
            LabeledContent("Estimated interest") {
                LumenMoneyText(money: payoff.interest, size: .row, estimated: true)
            }
            LabeledContent("Remaining after horizon") { MacMoneyText(money: payoff.remaining) }
            DisclosureGroup("Payment schedule") {
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(payoff.rows.indices, id: \.self) { index in
                        let row = payoff.rows[index]
                        DisclosureGroup {
                            LabeledContent("Principal") { MacMoneyText(money: row.principal) }
                            LabeledContent("Interest") { MacMoneyText(money: row.interest) }
                            LabeledContent("Fees") { MacMoneyText(money: row.fees) }
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                if let value = book.capital.debts.first(where: { $0.debt.id == row.debt.id }) {
                                    Text(verbatim: value.debt.definition.name)
                                }
                                HStack {
                                    MacFinancialDateText(day: row.date)
                                    Spacer()
                                    MacMoneyText(money: row.total)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
