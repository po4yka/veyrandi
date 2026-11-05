#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One repayment scenario across the open owed debts of the budget currency. Saving creates no payment.
    struct NativeDebtPayoffForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        let debtID: EntityID<Debt>
        let today: FinancialDate
        @State private var operationID = UUID()
        @State private var budgetText = ""
        @State private var horizonText = "120"
        @State private var start = Date()
        @State private var strategy = RetainedDebtPayoffStrategy.avalanche
        @State private var prepared: NativeDebtPayoffPrepared?
        @FocusState private var focused: String?

        private let identifier = "native.debt.payoff"
        private var source: DebtPlan? { ledger.book?.capital.debts.first { $0.debt.id == debtID } }
        private var budget: Money? {
            guard let currency = source?.debt.definition.principal.currency else { return nil }
            return try? LocalizedMoneyInput.parse(budgetText, currency: currency, locale: locale)
        }
        private var horizon: Int? { Int(horizonText.trimmingCharacters(in: .whitespaces)) }

        var body: some View {
            NativeDebtReviewSheet(
                title: "Run a repayment scenario", saved: "Repayment plan saved", identifier: identifier,
                canReview: budget?.isPositive == true && horizon != nil, prepare: prepare, refusal: refusal,
                onDiscard: { operationID = UUID(); prepared = nil }, fields: { fields }, review: { reviewFacts }
            )
            .onAppear {
                if let date = (try? NativeDebtPayoffDates.monthly(onDayOf: today, after: today, count: 1))?.first,
                    let shown = NativeFinancialDay.display(date)
                {
                    start = shown
                }
            }
        }

        @ViewBuilder private var fields: some View {
            Section {
                NativeDebtMoneyField(
                    title: "Monthly repayment budget", text: $budgetText, id: "\(identifier).budget",
                    focused: $focused)
                NativeDebtMoneyField(
                    title: "Horizon · months", text: $horizonText, id: "\(identifier).horizon", focused: $focused)
                DatePicker(selection: $start, displayedComponents: .date) { Text.shell("First payment date") }
                    .accessibilityIdentifier("\(identifier).start")
                Picker(selection: $strategy) {
                    Text.shell("Highest interest first").tag(RetainedDebtPayoffStrategy.avalanche)
                    Text.shell("Smallest balance first").tag(RetainedDebtPayoffStrategy.snowball)
                    Text.shell("Explicit priority").tag(RetainedDebtPayoffStrategy.priority)
                } label: {
                    Text.shell("Payment strategy")
                }
                .accessibilityIdentifier("\(identifier).strategy")
            }
        }

        @ViewBuilder private var reviewFacts: some View {
            if let prepared {
                Section {
                    NativeDebtAmountRow(
                        "Estimated interest", NativeDebtPayoffFacts(prepared.payoff).interest, approximate: true,
                        id: "\(identifier).review.interest")
                    NativeDebtAmountRow(
                        "Remaining after horizon", prepared.payoff.remaining, id: "\(identifier).review.remaining")
                    LabeledContent {
                        Text.shell("Unchanged").foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Account balances")
                    }
                    if prepared.otherCurrencyDebts > 0 {
                        Text.shell("Debts in other currencies are not in this plan.")
                            .accessibilityIdentifier("\(identifier).review.otherCurrency")
                    }
                }
                if !hidden {
                    NativeDebtPayoffSchedule(payoff: prepared.payoff)
                }
            }
        }

        private func prepare() throws -> NativeDebtReviewCommand {
            guard let read = ledger.financialRead, let budget, let horizon, let first = NativeFinancialDay.from(start)
            else { throw DomainValidationError.conflict }
            let value = try NativeDebtPayoffPreparation.prepare(
                .init(
                    debt: debtID, budget: budget, start: first, horizonMonths: horizon, strategy: strategy,
                    operationID: operationID),
                read: read, cutoff: today, deviceID: ledger.deviceID, at: Date())
            prepared = value
            return .init(command: value.command, expectedBasis: value.expectedBasis)
        }

        private func refusal(_ error: any Error) -> LocalizedStringKey? {
            switch error as? NativeDebtPayoffRefusal {
            case .some(.nothingToPlan): "There is no open debt to simulate."
            case .some(.startNotAfterToday): "Choose a later date."
            case .some(.budgetBelowMinimums): "The budget is below the minimum payment."
            case .some(.balanceDoesNotDecrease): "These payments do not reduce the balance."
            case .some(.unavailable), nil: nil
            }
        }
    }

    /// Totals read from the retained schedule, so a later change of the debt cannot alter them.
    struct NativeDebtPayoffFacts {
        let payoff: RetainedDebtPayoff
        let interest: Money?
        let total: Money?
        let months: Int
        init(_ payoff: RetainedDebtPayoff) {
            self.payoff = payoff
            let zero = try? Money(.zero, currency: payoff.budget.currency)
            interest = payoff.rows.reduce(zero) { sum, row in try? sum?.adding(row.interest) }
            total = payoff.rows.reduce(zero) { sum, row in try? sum?.adding(row.total) }
            months = Set(payoff.rows.map(\.date)).count
        }
    }

    /// The retained schedule rows, in date order.
    struct NativeDebtPayoffSchedule: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        let payoff: RetainedDebtPayoff

        var body: some View {
            Section {
                ForEach(Array(payoff.rows.enumerated()), id: \.offset) { _, row in
                    LabeledContent {
                        Text(verbatim: Localizer(locale: locale).money(row.total)).monospacedDigit()
                            .foregroundStyle(Color.primary)
                    } label: {
                        Text(verbatim: name(row)).foregroundStyle(Color.primary)
                        if let day = NativeFinancialDay.display(row.date) {
                            Text(day, style: .date)
                        }
                    }
                    .accessibilityElement(children: .combine).accessibilityIdentifier("native.debt.payoff.row")
                }
            } header: {
                Text.shell("Payment schedule")
            }
        }

        private func name(_ row: RetainedDebtPayoffRow) -> String {
            ledger.book?.capital.debts.first { $0.debt.id == row.debt.id }?.debt.definition.name
                ?? Localizer(locale: locale)("Debt")
        }
    }
#endif
