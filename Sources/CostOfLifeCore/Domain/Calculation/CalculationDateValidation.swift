enum CalculationDateValidation {
    static func requirePolicy(query: CalculationQuery, eligibility: CalculationDateEligibility) throws {
        if query.kind == .balance, query.dates.dateBasis != .financial {
            throw DomainValidationError.invalidValue("balance date basis")
        }
        if eligibility == .forecastHorizon {
            guard query.kind == .forecast || query.kind == .scenario, let period = query.dates.period,
                period.end >= query.dates.cutoff
            else {
                throw DomainValidationError.invalidValue("forecast horizon")
            }
        }
    }

    static func gaps(
        query: CalculationQuery, inputs: [ResolvedCalculationInput], eligibility: CalculationDateEligibility
    ) -> Set<CalculationGap> {
        let byReference = Dictionary(uniqueKeysWithValues: inputs.map { ($0.record.reference, $0) })
        var gaps: Set<CalculationGap> = []
        for selected in Set(query.selection).union(inputs.filter { $0.dates != nil }.map(\.record.reference)) {
            guard let input = byReference[selected] else {
                gaps.insert(.missingRecord(selected))
                continue
            }
            guard let date = selectedDate(input.dates, basis: query.dates.dateBasis) else {
                gaps.insert(.missingDate(selected, query.dates.dateBasis))
                continue
            }
            if outsidePeriod(
                date: date, financial: input.dates?.financialDate, query: query, eligibility: eligibility
            ) {
                gaps.insert(.outsideDates(selected))
            }
            if eligibility == .asOf, let financial = input.dates?.financialDate {
                let future = financial > query.dates.cutoff || date > query.dates.cutoff
                if future { gaps.insert(.outsideDates(selected)) }
            }
        }
        return gaps
    }

    private static func outsidePeriod(
        date: FinancialDate, financial: FinancialDate?, query: CalculationQuery, eligibility: CalculationDateEligibility
    ) -> Bool {
        guard let period = query.dates.period else { return false }
        if date < period.start || date > period.end { return true }
        guard eligibility == .forecastHorizon, let financial else { return false }
        return financial < period.start || financial > period.end
    }

    static func selectedDate(_ roles: DateRoles?, basis: CalculationDateBasis) -> FinancialDate? {
        switch basis {
        case .financial: return roles?.financialDate
        case .localEvent: return roles?.event?.date
        case .booking: return roles?.bank.booking
        case .value: return roles?.bank.value
        }
    }
}
