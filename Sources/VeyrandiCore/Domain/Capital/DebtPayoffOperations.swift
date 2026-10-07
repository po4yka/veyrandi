extension DebtPayoffState {
    mutating func accrue(from start: FinancialDate, to end: FinancialDate) throws {
        for index in request.loans.indices {
            let input = request.loans[index].input
            let accrued = try DebtAccrual.interest(principal: balances[index], input: input, from: start, to: end)
            interests[index] = try interests[index].adding(accrued)
            fees[index] = try fees[index].adding(ExactRational(request.loans[index].feesByDate[end]?.amount ?? .zero))
        }
    }

    mutating func pay(_ index: Int, date: FinancialDate, amount: ExactRational) throws -> ExactRational {
        var available = try amount.divided(by: reportingMultipliers[index])
        let firstFees = request.order == .feesInterestPrincipal
        let first = try CapitalArithmetic.minimum(available, firstFees ? fees[index] : interests[index])
        available = try available.subtracting(first)
        let second = try CapitalArithmetic.minimum(available, firstFees ? interests[index] : fees[index])
        available = try available.subtracting(second)
        let principal = try CapitalArithmetic.minimum(available, balances[index])
        balances[index] = try balances[index].subtracting(principal)
        let fee = firstFees ? first : second
        let interest = firstFees ? second : first
        fees[index] = try fees[index].subtracting(fee)
        interests[index] = try interests[index].subtracting(interest)
        let used = try principal.adding(fee).adding(interest)
        if used.isPositive {
            payments.append(
                try DebtPayoffPayment(
                    actualSettlement: nil,
                    debt: ScopedReference(
                        spaceID: context.basis.spaceID,
                        id: request.loans[index].input.debt.id), date: date,
                    principal: CapitalArithmetic.money(principal, currency: currency(index)),
                    exactPrincipal: ExactQuantity(value: principal, unit: .money(currency(index))),
                    exactInterest: ExactQuantity(value: interest, unit: .money(currency(index))),
                    exactFees: ExactQuantity(value: fee, unit: .money(currency(index))),
                    interest: CapitalArithmetic.money(interest, currency: currency(index)),
                    fees: CapitalArithmetic.money(fee, currency: currency(index))))
        }
        return try used.multiplied(by: reportingMultipliers[index])
    }

    func ordered(date: FinancialDate) throws -> [Int] {
        switch request.strategy {
        case .priority(let references):
            return references.compactMap { ref in request.loans.firstIndex(where: { $0.input.debt.id == ref.id }) }
        case .snowball:
            return try balances.indices.sorted { first, second in
                let left = try total(first).multiplied(by: reportingMultipliers[first])
                let right = try total(second).multiplied(by: reportingMultipliers[second])
                let order = try left.compared(to: right)
                return order == .orderedSame ? stable(first) < stable(second) : order == .orderedAscending
            }
        case .avalanche:
            return request.loans.indices.sorted { first, second in
                let left = rate(first, date: date)
                let right = rate(second, date: date)
                return left == right ? stable(first) < stable(second) : left > right
            }
        }
    }
    private func stable(_ index: Int) -> String { request.loans[index].input.debt.id.rawValue.uuidString }
    private func rate(_ index: Int, date: FinancialDate) -> ExactDecimal {
        // An interest-free loan accrues nothing, whatever its terms say.
        guard request.loans[index].input.accrualPolicy != .interestFree else { return .zero }
        return request.loans[index].input.terms.first {
            $0.metadata.state.hasFinancialEffect && $0.effective.contains(date)
        }?
        .annualRate ?? .zero
    }
}
