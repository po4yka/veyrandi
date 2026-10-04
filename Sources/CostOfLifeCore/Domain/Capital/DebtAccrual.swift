enum DebtAccrual {
    static func interest(
        principal: ExactRational, input: DebtCalculationInput,
        from start: FinancialDate, to end: FinancialDate
    ) throws -> ExactRational {
        guard start <= end else { throw DomainValidationError.outOfRange("debt accrual interval") }
        if input.accrualPolicy == .interestFree || start == end || principal.isZero { return .zero }
        var boundaries: Set<FinancialDate> = [start, end]
        for term in input.terms where term.metadata.state.hasFinancialEffect {
            if term.effective.start > start && term.effective.start < end { boundaries.insert(term.effective.start) }
            if term.effective.end >= start && term.effective.end < end {
                boundaries.insert(try term.effective.end.adding(days: 1))
            }
        }
        let dates = boundaries.sorted()
        var total = ExactRational.zero
        for index in 0..<(dates.count - 1) {
            guard
                let term = input.terms.first(where: {
                    $0.metadata.state.hasFinancialEffect && $0.effective.contains(dates[index])
                })
            else { throw DomainValidationError.missingReference("debt rate interval") }
            total = try total.adding(
                principal.multiplied(by: ExactRational(term.annualRate))
                    .multiplied(
                        by: CapitalDayCount.yearFraction(
                            from: dates[index], to: dates[index + 1],
                            convention: input.dayCount)))
        }
        return total
    }
}
