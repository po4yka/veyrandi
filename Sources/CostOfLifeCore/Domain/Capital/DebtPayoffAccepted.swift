extension DebtPayoffState {
    func timeline(through end: FinancialDate) -> [FinancialDate] {
        let settlementDates = request.loans.flatMap { $0.input.settlements }.filter {
            $0.settlement.metadata.state.hasFinancialEffect && $0.date > context.cutoff && $0.date <= end
        }.map(\.date)
        let feeDates = request.loans.flatMap { $0.feesByDate.keys }.filter { $0 > context.cutoff && $0 <= end }
        return Set(request.dates + settlementDates + feeDates).sorted()
    }
    func hasFutureSettlement(from date: FinancialDate, through end: FinancialDate) -> Bool {
        request.loans.contains { loan in
            if loan.feesByDate.contains(where: { $0.key > date && $0.key <= end && $0.value.isPositive }) {
                return true
            }
            return loan.input.settlements.contains {
                $0.settlement.metadata.state.hasFinancialEffect && $0.date > date && $0.date <= end
            }
        }
    }
    mutating func applyAcceptedSettlements(on date: FinancialDate) throws {
        for index in request.loans.indices {
            let settlements = request.loans[index].input.settlements.filter {
                $0.settlement.metadata.state.hasFinancialEffect && $0.date == date
            }
            for dated in settlements.sorted(by: DebtSettlementOrder.before) {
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
