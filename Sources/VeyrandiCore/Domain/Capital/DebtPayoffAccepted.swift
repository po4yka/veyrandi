extension DebtPayoffState {
    func hasFutureSettlement(after date: FinancialDate) -> Bool {
        lastEffectDate.map { $0 > date } ?? false
    }
    mutating func applyAcceptedSettlements(on date: FinancialDate) throws {
        for index in request.loans.indices {
            for dated in acceptedByDate[index][date] ?? [] {
                try apply(dated.settlement, index: index, date: date)
            }
        }
    }
    private mutating func apply(_ settlement: DebtSettlement, index: Int, date: FinancialDate) throws {
        let principal = ExactRational(settlement.amounts.principal.amount)
        let interest = ExactRational(settlement.amounts.interest.amount)
        let fee = ExactRational(settlement.amounts.fees.amount)
        if case .payment = settlement.kind {
        } else {
            guard try principal.compared(to: balances[index]) != .orderedDescending,
                try interest.compared(to: interests[index]) != .orderedDescending,
                try fee.compared(to: fees[index]) != .orderedDescending
            else {
                throw DomainValidationError.outOfRange("noncash payoff settlement")
            }
        }
        balances[index] = try balances[index].subtracting(principal)
        interests[index] = try interests[index].subtracting(interest)
        fees[index] = try fees[index].subtracting(fee)
        for value in [balances[index], interests[index], fees[index]] where value.isNegative {
            credits[index] = try credits[index].subtracting(value)
        }
        balances[index] = CapitalArithmetic.positive(balances[index])
        interests[index] = CapitalArithmetic.positive(interests[index])
        fees[index] = CapitalArithmetic.positive(fees[index])
        if case .payment = settlement.kind {
            payments.append(
                DebtPayoffPayment(
                    actualSettlement: ScopedReference(
                        spaceID: context.basis.spaceID,
                        id: settlement.id),
                    debt: ScopedReference(
                        spaceID: context.basis.spaceID,
                        id: request.loans[index].input.debt.id), date: date, principal: settlement.amounts.principal,
                    exactPrincipal: MoneyCalculations.quantity(settlement.amounts.principal),
                    exactInterest: MoneyCalculations.quantity(settlement.amounts.interest),
                    exactFees: MoneyCalculations.quantity(settlement.amounts.fees),
                    interest: settlement.amounts.interest, fees: settlement.amounts.fees))
        }
    }
}

/// The dates a payoff run visits, grouped once so each date costs a lookup instead of a scan of every settlement.
struct DebtPayoffSchedule {
    /// Accepted settlements per loan in `(cutoff, last request date]`, in application order for each date.
    let acceptedByDate: [[FinancialDate: [DatedDebtSettlement]]]
    /// Request dates plus accepted settlement and fee dates, ascending.
    let timelineDates: [FinancialDate]
    /// The last date with an accepted settlement or a positive fee, or nil when there is none.
    let lastEffectDate: FinancialDate?

    init(request: DebtPayoffRequest, cutoff: FinancialDate) {
        let horizon = request.dates.last ?? cutoff
        var dates = Set(request.dates)
        var last: FinancialDate?
        acceptedByDate = request.loans.map { loan in
            let grouped = Dictionary(
                grouping: loan.input.settlements.filter {
                    $0.settlement.metadata.state.hasFinancialEffect && $0.date > cutoff && $0.date <= horizon
                }, by: \.date)
            for date in grouped.keys {
                dates.insert(date)
                last = max(last ?? date, date)
            }
            return grouped.mapValues { $0.sorted(by: DebtSettlementOrder.before) }
        }
        for loan in request.loans {
            for (date, fee) in loan.feesByDate where date > cutoff && date <= horizon {
                dates.insert(date)
                if fee.isPositive { last = max(last ?? date, date) }
            }
        }
        timelineDates = dates.sorted()
        lastEffectDate = last
    }
}
