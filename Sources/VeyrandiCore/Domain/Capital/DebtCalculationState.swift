import Foundation

struct DebtCalculationState {
    let input: DebtCalculationInput

    func position(at cutoff: FinancialDate) throws -> DebtPosition {
        var principal = ExactRational(input.debt.definition.principal.amount)
        var interest = ExactRational.zero
        var fees = ExactRational(input.initialFees.amount)
        var overpayment = ExactRational.zero
        var totals = [ExactRational.zero, .zero, .zero]
        let settlements = input.settlements.filter {
            $0.settlement.metadata.state.hasFinancialEffect && $0.date <= cutoff
        }
        let byDate = Dictionary(grouping: settlements.sorted(by: DebtSettlementOrder.before), by: \.date)
        let charges = input.fees.sorted { $0.date < $1.date }
        var nextCharge = 0
        let boundaries = try dates(to: cutoff)
        for (index, date) in boundaries.enumerated() {
            // A fee earns no interest, so it joins the balance at the first boundary on or after its date.
            while nextCharge < charges.count, charges[nextCharge].date <= date {
                fees = try fees.adding(ExactRational(charges[nextCharge].amount.amount))
                nextCharge += 1
            }
            for dated in byDate[date] ?? [] {
                let amounts = dated.settlement.amounts
                try requireNoncashCap(dated.settlement, principal: principal, interest: interest, fees: fees)
                principal = try principal.subtracting(ExactRational(amounts.principal.amount))
                interest = try interest.subtracting(ExactRational(amounts.interest.amount))
                fees = try fees.subtracting(ExactRational(amounts.fees.amount))
                let total = try ExactRational(amounts.principal.amount).adding(ExactRational(amounts.interest.amount))
                    .adding(ExactRational(amounts.fees.amount))
                let index = settlementIndex(dated.settlement.kind)
                totals[index] = try totals[index].adding(total)
            }
            try clampToCredit(&principal, overpayment: &overpayment)
            try clampToCredit(&interest, overpayment: &overpayment)
            try clampToCredit(&fees, overpayment: &overpayment)
            if index < boundaries.count - 1 {
                interest = try interest.adding(
                    DebtAccrual.interest(principal: principal, input: input, from: date, to: boundaries[index + 1]))
            }
        }
        let currency = input.debt.definition.principal.currency
        func quantity(_ value: ExactRational) -> ExactQuantity { ExactQuantity(value: value, unit: .money(currency)) }
        return DebtPosition(
            input: input, principal: quantity(principal), interest: quantity(interest), fees: quantity(fees),
            overpayment: quantity(overpayment), paid: quantity(totals[0]), waived: quantity(totals[1]),
            writtenOff: quantity(totals[2]))
    }

    /// A portion paid above what was owed is credit. The owed amount never goes negative.
    private func clampToCredit(_ owed: inout ExactRational, overpayment: inout ExactRational) throws {
        guard owed.isNegative else { return }
        overpayment = try overpayment.subtracting(owed)
        owed = .zero
    }

    private func dates(to cutoff: FinancialDate) throws -> [FinancialDate] {
        var dates: Set<FinancialDate> = [input.opened, cutoff]
        for settlement in input.settlements
        where settlement.settlement.metadata.state.hasFinancialEffect && settlement.date <= cutoff {
            dates.insert(settlement.date)
        }
        for term in input.terms where term.metadata.state.hasFinancialEffect {
            if term.effective.start > input.opened && term.effective.start < cutoff {
                dates.insert(term.effective.start)
            }
            if term.effective.end >= input.opened && term.effective.end < cutoff {
                dates.insert(try term.effective.end.adding(days: 1))
            }
        }
        return dates.sorted()
    }

    private func settlementIndex(_ kind: DebtSettlementKind) -> Int {
        switch kind {
        case .payment: return 0
        case .waiver: return 1
        case .writeOff: return 2
        }
    }

    private func requireNoncashCap(
        _ settlement: DebtSettlement, principal: ExactRational,
        interest: ExactRational, fees: ExactRational
    ) throws {
        if case .payment = settlement.kind { return }
        guard try ExactRational(settlement.amounts.principal.amount).compared(to: principal) != .orderedDescending,
            try ExactRational(settlement.amounts.interest.amount).compared(to: interest) != .orderedDescending,
            try ExactRational(settlement.amounts.fees.amount).compared(to: fees) != .orderedDescending
        else {
            throw DomainValidationError.outOfRange("noncash debt settlement")
        }
    }
}
