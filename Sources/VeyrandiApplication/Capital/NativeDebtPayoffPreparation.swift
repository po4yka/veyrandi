import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeDebtPaymentStep: Hashable, Sendable {
    public let date: FinancialDate
    public let amount: Money
    public init(date: FinancialDate, amount: Money) {
        self.date = date; self.amount = amount
    }
}

/// Planned payments at the minimum payment. They never change the remaining amount.
public struct NativeDebtPaymentTimeline: Hashable, Sendable {
    public let steps: [NativeDebtPaymentStep]
    /// False when the minimum payments do not clear the debt inside the 600 month horizon.
    public let clears: Bool

    /// Nil when the debt has no planned payments. The dates repeat monthly on the opening day after the cutoff.
    public static func evaluate(
        _ plan: DebtPlan, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> Self? {
        guard plan.debt.definition.direction == .owed, plan.debt.metadata.state.isActive,
            plan.opened <= cutoff, let minimum = plan.repayment.minimum, minimum.isPositive
        else { return nil }
        let dates = try NativeDebtPayoffDates.monthly(
            onDayOf: plan.opened, after: cutoff, count: NativeDebtPayoffDates.maximumMonths)
        let request = DebtPayoffRequest(
            loans: [try NativeDebtPayoffDates.loan(plan, events: read.ledger.events)], dates: dates,
            budgets: Dictionary(uniqueKeysWithValues: dates.map { ($0, minimum) }))
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: minimum.currency)
        guard let outcome = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: read.basis).value
        else { return nil }
        let steps = try outcome.payments.map { payment in
            NativeDebtPaymentStep(date: payment.date, amount: try NativeDebtPayoffDates.total(payment))
        }
        .filter(\.amount.isPositive)
        guard !steps.isEmpty else { return nil }
        return .init(steps: steps, clears: outcome.completed && outcome.paymentShortfall.isEmpty)
    }

    /// The earliest planned payment of these debts. Debts due on that day in the same currency add up.
    public static func next(
        of plans: [DebtPlan], read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> NativeDebtPaymentStep? {
        let firsts = try plans.compactMap { try evaluate($0, read: read, cutoff: cutoff)?.steps.first }
        guard let earliest = firsts.min(by: { $0.date < $1.date }) else { return nil }
        let due = firsts.filter { $0.date == earliest.date && $0.amount.currency == earliest.amount.currency }
        let total = try due.dropFirst().reduce(earliest.amount) { try $0.adding($1.amount) }
        return .init(date: earliest.date, amount: total)
    }
}

public enum NativeDebtPayoffDates {
    public static let maximumMonths = 600

    /// Monthly dates on the anchor day, clamped to the end of a shorter month.
    public static func monthly(onDayOf anchor: FinancialDate, after cutoff: FinancialDate, count: Int) throws
        -> [FinancialDate]
    {
        var year = cutoff.year
        var month = cutoff.month
        var result: [FinancialDate] = []
        while result.count < count {
            let date = try clamped(year: year, month: month, day: anchor.day)
            if date > cutoff { result.append(date) }
            month += 1
            if month > 12 { month = 1; year += 1 }
        }
        return result
    }

    /// One rounding of the exact payment.
    static func total(_ payment: DebtPayoffPayment) throws -> Money {
        try rounded(payment.exactPrincipal.adding(payment.exactInterest).adding(payment.exactFees))
    }

    static func rounded(_ quantity: ExactQuantity) throws -> Money {
        guard case .money(let currency) = quantity.unit else {
            throw DomainValidationError.invalidValue("payoff quantity")
        }
        return try MoneyCalculations.quantize(quantity, using: .init(scale: currency.minorUnits)).money
    }

    static func loan(_ plan: DebtPlan, events: [LedgerEvent]) throws -> DebtPayoffLoan {
        let currency = plan.debt.definition.principal.currency
        return try .init(
            input: plan.calculation(events: events),
            minimum: plan.repayment.minimum ?? Money(.zero, currency: currency),
            pauses: plan.repayment.pause.map { [$0] } ?? [])
    }

    private static func clamped(year: Int, month: Int, day: Int) throws -> FinancialDate {
        var day = day
        while day > 28 {
            if let date = try? FinancialDate(year: year, month: month, day: day) { return date }
            day -= 1
        }
        return try FinancialDate(year: year, month: month, day: day)
    }
}

public struct NativeDebtPayoffInput: Hashable, Sendable {
    public let debt: EntityID<Debt>
    public let operationID: UUID
    public var budget: Money
    public var start: FinancialDate
    public var horizonMonths: Int
    public var strategy: RetainedDebtPayoffStrategy
    public init(
        debt: EntityID<Debt>, budget: Money, start: FinancialDate, horizonMonths: Int,
        strategy: RetainedDebtPayoffStrategy, operationID: UUID = UUID()
    ) {
        self.debt = debt; self.budget = budget; self.start = start; self.horizonMonths = horizonMonths
        self.strategy = strategy; self.operationID = operationID
    }
}

public enum NativeDebtPayoffRefusal: Error, Hashable, Sendable {
    case nothingToPlan, startNotAfterToday, budgetBelowMinimums, balanceDoesNotDecrease, unavailable
}

public struct NativeDebtPayoffPrepared: Hashable, Sendable {
    public let payoff: RetainedDebtPayoff
    /// Open debts of other currencies. The plan does not include them, and the review says so.
    public let otherCurrencyDebts: Int
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}

/// Simulates one scenario over the open owed debts of the budget currency. Saving keeps the schedule beside the debt
/// and changes no balance and creates no payment.
public enum NativeDebtPayoffPreparation {
    public static func prepare(
        _ input: NativeDebtPayoffInput, read: FinancialEngineRead, cutoff: FinancialDate, deviceID: UUID,
        at instant: Date
    ) throws -> NativeDebtPayoffPrepared {
        guard let source = read.ledger.capital.debts.first(where: { $0.debt.id == input.debt }),
            source.debt.metadata.state.isActive
        else { throw DomainValidationError.conflict }
        guard input.start > cutoff else { throw NativeDebtPayoffRefusal.startNotAfterToday }
        guard (1...NativeDebtPayoffDates.maximumMonths).contains(input.horizonMonths), input.budget.isPositive else {
            throw NativeDebtPayoffRefusal.unavailable
        }
        let scope = try openDebts(read: read, cutoff: cutoff, currency: input.budget.currency)
        guard !scope.plans.isEmpty else { throw NativeDebtPayoffRefusal.nothingToPlan }
        let dates = try dates(from: input.start, count: input.horizonMonths)
        let request = DebtPayoffRequest(
            loans: try scope.plans.map { try NativeDebtPayoffDates.loan($0, events: read.ledger.events) },
            dates: dates, budgets: Dictionary(uniqueKeysWithValues: dates.map { ($0, input.budget) }),
            strategy: strategy(input.strategy, plans: scope.plans))
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: input.budget.currency)
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: read.basis)
        if result.gaps.contains("infeasible minimum payments") { throw NativeDebtPayoffRefusal.budgetBelowMinimums }
        guard let outcome = result.value, result.gaps.allSatisfy({ $0 == "payoff horizon exhausted" }) else {
            throw NativeDebtPayoffRefusal.unavailable
        }
        guard outcome.paymentShortfall.isEmpty else { throw NativeDebtPayoffRefusal.balanceDoesNotDecrease }
        let payoff = try RetainedDebtPayoff(
            strategy: input.strategy, budget: input.budget, start: input.start, horizonMonths: input.horizonMonths,
            rows: try rows(outcome, currency: input.budget.currency),
            remaining: try remaining(outcome, currency: input.budget.currency),
            interest: try addedInterest(
                outcome, scope: scope, dates: dates, cutoff: cutoff, currency: input.budget.currency),
            completed: outcome.completed,
            sourceDigest: try sourceDigest(read: read, currency: input.budget.currency, cutoff: cutoff))
        let plan = try DebtPlan(
            debt: source.debt, opened: source.opened, terms: source.terms, settlements: source.settlements,
            fees: source.fees, policy: source.policy, repayment: source.repayment, payoff: payoff)
        let values = [
            input.operationID.uuidString, source.debt.id.rawValue.uuidString,
            String(source.debt.metadata.revision.rawValue), String(describing: input), payoff.sourceDigest,
            deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        let target = LedgerEntityReference.debt(.init(spaceID: read.basis.spaceID, id: source.debt.id))
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID,
                payloadDigest: SHA256.hash(data: try JSONEncoder().encode(values))
                    .map { String(format: "%02x", $0) }.joined(),
                expectedRevisions: [.init(target: target, revision: source.debt.metadata.revision)]),
            operations: [.debt(plan)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(
            payoff: payoff, otherCurrencyDebts: scope.otherCurrency, command: command, expectedBasis: read.basis)
    }

    /// The inputs a retained schedule used, with no revisions: saving the plan keeps it current. A debt that opens
    /// after the save enters the digest on its opening date, so the plan then reads as changed.
    public static func sourceDigest(
        read: FinancialEngineRead, currency: Currency, cutoff: FinancialDate
    ) throws -> String {
        let values = read.ledger.capital.debts.filter {
            $0.debt.definition.direction == .owed && $0.debt.metadata.state.isActive
                && $0.debt.definition.principal.currency == currency && $0.opened <= cutoff
        }
        .map { plan in
            [
                plan.debt.id.rawValue.uuidString, plan.debt.definition.principal.amount.canonicalString,
                String(describing: plan.opened),
                String(describing: plan.policy), String(describing: plan.repayment),
                plan.terms.filter { $0.metadata.state.hasFinancialEffect }
                    .map { "\($0.effective.start) \($0.effective.end) \($0.annualRate.canonicalString)" }.sorted()
                    .joined(separator: ";"),
                plan.fees.map { "\($0.date) \($0.amount.amount.canonicalString)" }.sorted().joined(separator: ";"),
                plan.settlements.filter { $0.settlement.metadata.state.hasFinancialEffect }
                    .map { "\($0.date) \(String(describing: $0.settlement.amounts))" }.sorted().joined(separator: ";"),
            ]
            .joined(separator: "|")
        }
        .sorted()
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }

    public static func isCurrent(
        _ payoff: RetainedDebtPayoff, read: FinancialEngineRead, cutoff: FinancialDate
    ) -> Bool {
        (try? sourceDigest(read: read, currency: payoff.budget.currency, cutoff: cutoff)) == payoff.sourceDigest
    }

    private static func openDebts(
        read: FinancialEngineRead, cutoff: FinancialDate, currency: Currency
    ) throws -> (plans: [DebtPlan], otherCurrency: Int, outstanding: ExactRational) {
        var plans: [DebtPlan] = []
        var other = 0
        var outstanding = ExactRational.zero
        for plan in read.ledger.capital.debts
        where plan.debt.definition.direction == .owed && plan.debt.metadata.state.isActive && plan.opened <= cutoff {
            let debtCurrency = plan.debt.definition.principal.currency
            let context = try FinancialCalculationContext(
                basis: read.basis, cutoff: cutoff, reportingCurrency: debtCurrency)
            guard
                let position = try DebtEngine.evaluate(
                    plan.calculation(events: read.ledger.events), context: context, currentBasis: read.basis
                ).value,
                !position.principal.value.isZero || !position.interest.value.isZero || !position.fees.value.isZero
            else { continue }
            if debtCurrency == currency {
                plans.append(plan)
                outstanding = try outstanding.adding(position.principal.value).adding(position.interest.value)
                    .adding(position.fees.value)
            } else {
                other += 1
            }
        }
        return (plans, other, outstanding)
    }

    private static func dates(from start: FinancialDate, count: Int) throws -> [FinancialDate] {
        let dayBefore = try start.adding(days: -1)
        return try NativeDebtPayoffDates.monthly(onDayOf: start, after: dayBefore, count: count)
    }

    private static func strategy(_ value: RetainedDebtPayoffStrategy, plans: [DebtPlan]) -> DebtPayoffStrategy {
        switch value {
        case .avalanche: .avalanche
        case .snowball: .snowball
        case .priority:
            .priority(
                plans.sorted {
                    $0.repayment.priority == $1.repayment.priority
                        ? $0.debt.id.rawValue.uuidString < $1.debt.id.rawValue.uuidString
                        : $0.repayment.priority < $1.repayment.priority
                }
                .map { .init(spaceID: $0.debt.metadata.spaceID, id: $0.debt.id) })
        }
    }

    /// One row per debt and date. The engine reports a minimum and an extra payment separately.
    private static func rows(_ outcome: DebtPayoffOutcome, currency: Currency) throws -> [RetainedDebtPayoffRow] {
        var merged: [DebtPayoffPayment] = []
        for payment in outcome.payments.sorted(by: { $0.date < $1.date }) {
            if let index = merged.firstIndex(where: { $0.date == payment.date && $0.debt == payment.debt }) {
                merged[index] = try merged[index].merging(payment)
            } else {
                merged.append(payment)
            }
        }
        return try merged.compactMap { payment in
            let total = try NativeDebtPayoffDates.total(payment)
            guard total.isPositive else { return nil }
            return try .init(
                date: payment.date, debt: payment.debt,
                principal: NativeDebtPayoffDates.rounded(payment.exactPrincipal),
                interest: NativeDebtPayoffDates.rounded(payment.exactInterest),
                fees: NativeDebtPayoffDates.rounded(payment.exactFees), total: total)
        }
    }

    private static func remaining(_ outcome: DebtPayoffOutcome, currency: Currency) throws -> Money {
        let zero = ExactQuantity(value: .zero, unit: .money(currency))
        return try NativeDebtPayoffDates.rounded(
            outcome.remainingExact.values.reduce(zero) { try $0.adding($1) })
    }

    /// Everything paid or still owed at the end, less the opening amount and the dated fees of the plan period.
    private static func addedInterest(
        _ outcome: DebtPayoffOutcome, scope: (plans: [DebtPlan], otherCurrency: Int, outstanding: ExactRational),
        dates: [FinancialDate], cutoff: FinancialDate, currency: Currency
    ) throws -> Money {
        var value = try outcome.remainingExact.values.reduce(ExactRational.zero) { try $0.adding($1.value) }
        for payment in outcome.payments {
            value = try value.adding(payment.exactPrincipal.value).adding(payment.exactInterest.value)
                .adding(payment.exactFees.value)
        }
        value = try value.subtracting(scope.outstanding)
        let last = dates.last ?? cutoff
        for plan in scope.plans {
            for fee in plan.fees where fee.date > cutoff && fee.date <= last {
                value = try value.subtracting(ExactRational(fee.amount.amount))
            }
        }
        return try NativeDebtPayoffDates.rounded(.init(value: value.isNegative ? .zero : value, unit: .money(currency)))
    }
}
