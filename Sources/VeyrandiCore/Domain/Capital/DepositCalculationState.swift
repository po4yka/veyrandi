import Foundation

struct DepositCalculationState {
    let input: DepositCalculationInput
    let end: FinancialDate
    let terms: [DepositTerms]
    let earlyClose: Bool
    let replacementRate: ExactDecimal?
    let earlyFee: Money

    init(input: DepositCalculationInput, end: FinancialDate, closeEarly: Bool) throws {
        self.input = input
        self.end = end
        terms = input.terms.filter { $0.metadata.state.hasFinancialEffect }.sorted {
            $0.effective.start < $1.effective.start
        }
        for (index, term) in terms.enumerated() {
            guard term.agreement.id == input.agreement.id else {
                throw DomainValidationError.missingReference("deposit owner")
            }
            if index > 0, terms[index - 1].effective.end >= term.effective.start {
                throw DomainValidationError.invalidValue("overlapping deposit terms")
            }
        }
        let policy = terms.first { $0.effective.contains(end) }?.policy
        let early = closeEarly && end < input.maturity
        earlyClose = early
        if early, policy == nil { throw DomainValidationError.missingReference("early-close terms") }
        if early, case .prohibited = policy?.earlyWithdrawal {
            throw DomainValidationError.invalidState("early withdrawal prohibited")
        }
        if early, case .replacementAnnualRate(let rate) = policy?.earlyWithdrawal {
            replacementRate = rate
        } else {
            replacementRate = nil
        }
        if early, case .fee(let fee) = policy?.earlyWithdrawal {
            earlyFee = fee
        } else {
            earlyFee = Money(.zero, currency: input.agreement.principal.currency)
        }
        try earlyFee.require(currency: input.agreement.principal.currency)
        for flow in input.cashFlows {
            try flow.money.require(currency: input.agreement.principal.currency)
            guard flow.date >= input.opened else { throw DomainValidationError.outOfRange("deposit flow date") }
            let withdrawsEarly = flow.money.isNegative && flow.date <= end && flow.date < input.maturity
            let prohibited = terms.first { $0.effective.contains(flow.date) }?.policy.earlyWithdrawal == .prohibited
            if withdrawsEarly && prohibited {
                throw DomainValidationError.invalidState("early withdrawal prohibited")
            }
        }
    }

    func evaluate() throws -> DepositScenario {
        let boundaries = try boundaryDates()
        var balance = ExactRational(input.agreement.principal.amount)
        var netAccrued = ExactRational.zero
        var gross = ExactRational.zero
        var tax = ExactRational.zero
        var netPrincipal = balance
        let flowsByDate = Dictionary(grouping: input.cashFlows, by: \.date)
        for (index, date) in boundaries.enumerated() {
            for flow in flowsByDate[date] ?? [] {
                balance = try balance.adding(ExactRational(flow.money.amount))
                netPrincipal = try netPrincipal.adding(ExactRational(flow.money.amount))
            }
            guard !balance.isNegative else { throw DomainValidationError.outOfRange("deposit withdrawal balance") }
            guard index < boundaries.count - 1 else { break }
            let next = boundaries[index + 1]
            guard let term = terms.first(where: { $0.effective.contains(date) }) else {
                throw DomainValidationError.missingReference("deposit rate interval")
            }
            let accrued = try balance.multiplied(by: ExactRational(replacementRate ?? term.policy.annualRate))
                .multiplied(by: CapitalDayCount.yearFraction(from: date, to: next, convention: term.policy.dayCount))
            let withheld = try accrued.multiplied(by: ExactRational(term.policy.userTaxRate))
            gross = try gross.adding(accrued)
            tax = try tax.adding(withheld)
            netAccrued = try netAccrued.adding(accrued.subtracting(withheld))
            if try capitalizes(on: next, policy: term.policy) {
                let credited = try ExactRational(
                    CapitalArithmetic.money(netAccrued, currency: input.agreement.principal.currency).amount)
                balance = try balance.adding(credited)
                netAccrued = try netAccrued.subtracting(credited)
            }
        }
        let currency = input.agreement.principal.currency
        func quantity(_ value: ExactRational) -> ExactQuantity { ExactQuantity(value: value, unit: .money(currency)) }
        let value = try balance.adding(netAccrued)
        guard try value.compared(to: ExactRational(earlyFee.amount)) != .orderedAscending else {
            throw DomainValidationError.outOfRange("early-close fee")
        }
        let terminal = try value.subtracting(ExactRational(earlyFee.amount))
        return DepositScenario(
            input: input, earlyClose: earlyClose, principal: quantity(netPrincipal), grossInterest: quantity(gross),
            userTax: quantity(tax),
            earlyFee: MoneyCalculations.quantity(earlyFee), terminal: quantity(terminal))
    }

    private func boundaryDates() throws -> [FinancialDate] {
        var dates: Set<FinancialDate> = [input.opened, end]
        for term in terms {
            if term.effective.start > input.opened && term.effective.start < end { dates.insert(term.effective.start) }
            if term.effective.end < end {
                let next = try term.effective.end.adding(days: 1)
                if next > input.opened { dates.insert(next) }
            }
        }
        for flow in input.cashFlows where flow.date <= end { dates.insert(flow.date) }
        var date = input.opened
        while date < end {
            let previous = date
            date = try date.adding(days: 1)
            let policy = terms.first(where: { $0.effective.contains(previous) })?.policy
            if let policy, try capitalizes(on: date, policy: policy) {
                dates.insert(date)
            }
        }
        return dates.sorted()
    }

    private func capitalizes(on date: FinancialDate, policy: DepositPolicy) throws -> Bool {
        guard case .compound(let schedule) = policy.interest else { return false }
        return try DepositCapitalization.matches(date, anchor: input.opened, schedule: schedule)
    }
}
