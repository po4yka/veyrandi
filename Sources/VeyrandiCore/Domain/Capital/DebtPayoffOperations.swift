import Foundation

extension DebtPayoffState {
    /// Interest accrues over the open segment of each loan, not date by date. A non-additive day count such as
    /// 30/360 then gives the same interest whatever zero-effect dates lie inside the segment.
    mutating func accrue(to date: FinancialDate) throws {
        for index in request.loans.indices {
            let input = request.loans[index].input
            let accrued = try DebtAccrual.interest(
                principal: balances[index], input: input, from: segmentStarts[index], to: date)
            interests[index] = try interests[index].adding(accrued.subtracting(segmentInterest[index]))
            segmentInterest[index] = accrued
            fees[index] = try fees[index].adding(feeCharges[index][date] ?? .zero)
        }
    }

    /// A payment or an accepted settlement changes the principal, so it ends the segment of its loan.
    mutating func closeSegment(_ index: Int, on date: FinancialDate) {
        segmentStarts[index] = date
        segmentInterest[index] = .zero
    }

    /// A payment posts the accrued interest in whole minor units (half-even), as a lender's ledger does. Dates without
    /// a payment never round, so sub-minor interest still carries, and the exact denominators stop growing.
    private mutating func postInterest(_ index: Int) throws {
        let posted = try CapitalArithmetic.money(interests[index], currency: currency(index))
        interests[index] = ExactRational(posted.amount)
    }

    mutating func pay(_ index: Int, date: FinancialDate, amount: ExactRational) throws -> ExactRational {
        var available = try amount.divided(by: reportingMultipliers[index])
        if amount.isPositive { try postInterest(index) }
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
            closeSegment(index, on: date)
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
