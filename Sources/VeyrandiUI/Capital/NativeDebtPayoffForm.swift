#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeDebtPayoffForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        let debtID: EntityID<Debt>
        let today: FinancialDate
        @State private var operationID = UUID()
        @State private var budgetText = ""
        @State private var horizonText = "120"
        @State private var chosenStart: Date?
        @State private var strategy = RetainedDebtPayoffStrategy.avalanche
        @FocusState private var focused: String?

        private let identifier = "native.debt.payoff"
        private var source: DebtPlan? { ledger.book?.capital.debts.first { $0.debt.id == debtID } }
        private var budget: Money? {
            guard let currency = source?.debt.definition.principal.currency else { return nil }
            return LocalizedMoneyInput.money(budgetText, currency: currency, locale: locale)
        }
        private var start: Binding<Date> {
            Binding(get: { chosenStart ?? ledger.now() }, set: { chosenStart = $0 })
        }
        private var horizon: Int? { Int(horizonText.trimmingCharacters(in: .whitespaces)) }

        var body: some View {
            NativeDebtReviewSheet(
                title: "Run a repayment scenario", saved: "Repayment plan saved", identifier: identifier,
                canReview: budget?.isPositive == true && horizon != nil, prepare: prepare,
                command: { .init(command: $0.command, expectedBasis: $0.expectedBasis) }, refusal: refusal,
                onDiscard: { operationID = UUID() }, fields: { fields }, review: reviewFacts
            )
            .onAppear {
                if let date = NativeDebtPayoffDates.firstMonthly(onDayOf: today, after: today),
                    let shown = NativeFinancialDay.display(date)
                {
                    chosenStart = shown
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
                DatePicker(selection: start, displayedComponents: .date) { Text.shell("First payment date") }
                    .accessibilityIdentifier("\(identifier).start")
                LumenPicker(selection: $strategy) {
                    Text.shell("Highest interest first").tag(RetainedDebtPayoffStrategy.avalanche)
                    Text.shell("Smallest balance first").tag(RetainedDebtPayoffStrategy.snowball)
                    Text.shell("Explicit priority").tag(RetainedDebtPayoffStrategy.priority)
                } label: {
                    Text.shell("Payment strategy")
                }
                .accessibilityIdentifier("\(identifier).strategy")
            }
        }

        @ViewBuilder private func reviewFacts(_ prepared: NativeDebtPayoffPrepared) -> some View {
            Section {
                NativeDebtAmountRow(
                    "Estimated interest", prepared.payoff.interest, approximate: true,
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
                NativeDebtPayoffSchedule(payoff: prepared.payoff, keepsMoney: true)
            }
        }

        private func prepare() throws -> NativeDebtPayoffPrepared {
            guard let read = ledger.financialRead, let budget, let horizon,
                let first = NativeFinancialDay.from(start.wrappedValue)
            else { throw DomainValidationError.conflict }
            return try NativeDebtPayoffPreparation.prepare(
                .init(
                    debt: debtID, budget: budget, start: first, horizonMonths: horizon, strategy: strategy,
                    operationID: operationID),
                read: read, cutoff: today, deviceID: ledger.deviceID, at: ledger.now())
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

    struct NativeDebtPayoffSchedule: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures
        let payoff: RetainedDebtPayoff
        var keepsMoney = false

        var body: some View {
            Section {
                ForEach(Array(payoff.rows.enumerated()), id: \.offset) { _, row in
                    let time =
                        keepsMoney
                        ? nil
                        : figures.text(row.total, on: ledger.financialDay(referenceDate), as: .cost, estimated: false)
                    LabeledContent {
                        Text(verbatim: time?.shown ?? Localizer(locale: locale).money(row.total)).monospacedDigit()
                            .foregroundStyle(Color.primary)
                            .accessibilityLabel(
                                Text(verbatim: time?.spoken ?? Localizer(locale: locale).money(row.total)))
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
