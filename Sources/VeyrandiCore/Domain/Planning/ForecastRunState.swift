struct ForecastRunState {
    let read: ForecastRead
    var initial: [Currency: ExactRational] = [:]
    var flows: [ForecastFlow] = []
    var gaps: Set<ForecastGap> = []
    var actuals: [ScopedReference<EventComponent>: (Money, FinancialDate, ObligationDirection?)] = [:]

    mutating func captureBalances() throws {
        let currencies =
            read.records.units.map(\.currency) + [read.reportingCurrency]
            + read.records.events.flatMap { $0.movements.map { $0.amount.currency } }
            + read.records.obligations.map { $0.terms.due.currency }
            + read.records.assumptions.compactMap { $0.money?.currency }
            + read.records.rates.flatMap { [$0.pair.source, $0.pair.destination] }
        try FundingArithmetic.validateCurrencies(currencies)
        for unit in read.records.units where unit.metadata.state.hasFinancialEffect {
            let reference = ScopedReference(spaceID: read.basis.spaceID, id: unit.id)
            guard case .anchored(let balance) = read.records.startingBalances[reference] else {
                if let opening = read.records.futureOpenings[reference], opening.date <= read.horizon.start { continue }
                gaps.insert(.balance(reference)); continue
            }
            try balance.require(currency: unit.currency)
            initial[unit.currency] = try (initial[unit.currency] ?? .zero).adding(ExactRational(balance.amount))
        }
    }

    mutating func captureActuals() throws {
        var movements: Set<EntityID<AccountMovement>> = []
        let units = Set(read.records.units.filter { $0.metadata.state.hasFinancialEffect }.map(\.id))
        let sides = CoverageSides(
            spaceID: read.basis.spaceID, accounts: read.records.accounts, units: read.records.units,
            events: read.records.events)
        for event in read.records.events where event.metadata.state.hasFinancialEffect {
            for component in event.components {
                let reference = ScopedReference(spaceID: read.basis.spaceID, id: component.id)
                guard actuals[reference] == nil else { throw DomainValidationError.duplicateIdentity }
                let direction = try sides.direction(
                    of: event.movements.filter { $0.component == reference }, component: reference)
                actuals[reference] = (component.amount, event.dates.financialDate, direction)
            }
            for movement in event.movements {
                guard movements.insert(movement.id).inserted else { throw DomainValidationError.duplicateIdentity }
                guard units.contains(movement.accountUnit.id) else {
                    throw DomainValidationError.missingReference("forecast movement unit")
                }
                let date = event.dates.financialDate
                guard event.affectsBalance, date > read.cutoff, date <= read.horizon.end else { continue }
                if read.records.hasBalance(movement.accountUnit, on: date) {
                    flows.append(
                        ForecastFlow(
                            source: .movement(ScopedReference(spaceID: read.basis.spaceID, id: movement.id)),
                            date: max(date, read.horizon.start), originalDate: date,
                            money: movement.amount, accountUnit: movement.accountUnit))
                }
            }
        }
    }

    mutating func captureObligations() throws {
        try validateCoverage()
        for obligation in read.records.obligations where obligation.metadata.state.hasFinancialEffect {
            let reference = ScopedReference(spaceID: read.basis.spaceID, id: obligation.id)
            let coverage = read.records.coverage.filter { $0.obligation == reference }
            let settlement = read.records.settlements[reference] ?? ObligationSettlement()
            let remaining = try obligation.remaining(
                after: coverage, waived: settlement.waived, cancelled: settlement.cancelled)
            try settlement.requireDisputeFits(due: obligation.terms.due)
            guard !remaining.isZero, obligation.terms.dueDate <= read.horizon.end else { continue }
            let money = obligation.terms.direction == .payable ? remaining.negated() : remaining
            flows.append(
                ForecastFlow(
                    source: .obligation(reference), date: max(obligation.terms.dueDate, read.horizon.start),
                    originalDate: obligation.terms.dueDate, money: money, accountUnit: nil))
        }
    }

    private mutating func validateCoverage() throws {
        let obligations = Dictionary(uniqueKeysWithValues: read.records.obligations.map { ($0.id, $0) })
        var known: [PaidCoverage] = []
        for item in read.records.coverage {
            guard let obligation = obligations[item.obligation.id] else {
                throw DomainValidationError.missingReference("forecast coverage obligation")
            }
            guard item.metadata.state.hasFinancialEffect else { continue }
            guard let (amount, date, direction) = actuals[item.actualComponent] else {
                gaps.insert(.coverageActual(item.actualComponent)); continue
            }
            if date > read.horizon.end && obligation.terms.dueDate <= read.horizon.end {
                gaps.insert(.coveredOutsideHorizon(item.obligation, item.actualComponent))
            }
            guard direction == obligation.terms.direction else {
                throw DomainValidationError.invalidValue("coverage actual direction")
            }
            try item.amounts.actualMoney.require(currency: amount.currency)
            known.append(item)
        }
        try CoverageValidation.validateActualCoverage(known, available: actuals.mapValues { $0.0 })
        for reference in read.records.settlements.keys where obligations[reference.id] == nil {
            throw DomainValidationError.missingReference("forecast settlement obligation")
        }
    }

    mutating func captureAssumptions() throws {
        for assumption in read.records.assumptions where assumption.metadata.state.hasFinancialEffect {
            if let replacement = assumption.replacedBy {
                if !read.records.obligations.contains(where: {
                    $0.id == replacement.id && $0.metadata.state.hasFinancialEffect
                }) {
                    gaps.insert(.replacement(replacement))
                }
                continue
            }
            let reference = ScopedReference(spaceID: read.basis.spaceID, id: assumption.id)
            if assumption.money == nil { gaps.insert(.assumptionAmount(reference)) }
            if assumption.date == nil { gaps.insert(.assumptionDate(reference)) }
            guard let money = assumption.money, let date = assumption.date else { continue }
            guard date <= read.horizon.end else { continue }
            flows.append(
                ForecastFlow(
                    source: .assumption(reference), date: max(date, read.horizon.start), originalDate: date,
                    money: money, accountUnit: nil))
        }
    }
}
