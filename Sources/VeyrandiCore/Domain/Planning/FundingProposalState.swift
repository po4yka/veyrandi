struct FundingProposalState {
    let run: FundingRun
    var available: ExactRational
    var sources: [ScopedReference<AccountUnit>: ExactRational]

    init(run: FundingRun, reserve: Money?) throws {
        self.run = run
        let reserve = reserve ?? Money(.zero, currency: run.read.reportingCurrency)
        try reserve.require(currency: run.read.reportingCurrency)
        try PlanningValidation.nonnegative(reserve)
        // Acceptance rejects a new allocation while a shortage exists, so a proposal offers no money then.
        available =
            run.exactShortage.value.isZero
            ? FundingArithmetic.positive(try run.exactUnassigned.subtracting(ExactRational(reserve.amount))) : .zero
        sources = run.sourceRemaining
    }

    func ordered(_ requests: [FundingRequest]) throws -> [FundingRequest] {
        let targets = Dictionary(uniqueKeysWithValues: run.read.records.targets.map { ($0.id, $0) })
        for request in requests {
            try request.target.require(spaceID: run.read.basis.spaceID)
            guard let target = targets[request.target.id], target.metadata.state.isActive else {
                throw DomainValidationError.missingReference("funding proposal target")
            }
        }
        return requests.sorted {
            let left = targets[$0.target.id]?.definition
            let right = targets[$1.target.id]?.definition
            let leftReserve = left?.minimumReserve?.isPositive ?? false
            let rightReserve = right?.minimumReserve?.isPositive ?? false
            if leftReserve != rightReserve { return leftReserve }
            if left?.priority != right?.priority { return (left?.priority ?? 0) > (right?.priority ?? 0) }
            if $0.order != $1.order { return $0.order < $1.order }
            return $0.target.id.rawValue.uuidString < $1.target.id.rawValue.uuidString
        }
    }

    mutating func proposal(_ request: FundingRequest) throws -> FundingProposal {
        let desired = ExactRational(request.money.amount)
        let factor = try reportingFactor(request.money.currency)
        var capacity = try available.divided(by: factor)
        if case .accountUnit(let reference) = request.source {
            try reference.require(spaceID: run.read.basis.spaceID)
            guard let unit = run.read.records.units.first(where: { $0.id == reference.id }),
                let source = sources[reference]
            else { throw DomainValidationError.missingReference("eligible funding proposal source") }
            try request.money.require(currency: unit.currency)
            capacity = try FundingArithmetic.minimum(capacity, FundingArithmetic.positive(source))
        }
        let fits = try desired.compared(to: capacity) != .orderedDescending
        let amount = try fits ? desired : request.allowPartial ? FundingArithmetic.minimum(desired, capacity) : .zero
        let suggested = try FundingArithmetic.money(amount, currency: request.money.currency, rounding: .floor)
        let assigned = ExactRational(suggested.amount)
        available = try available.subtracting(assigned.multiplied(by: factor))
        if case .accountUnit(let reference) = request.source {
            sources[reference] = try (sources[reference] ?? .zero).subtracting(assigned)
        }
        return try FundingProposal(
            request: request, suggested: suggested, shortage: request.money.subtracting(suggested),
            assignment: assignment(request, suggested: suggested))
    }

    private func reportingFactor(_ currency: Currency) throws -> ExactRational {
        guard
            let factor = try FundingArithmetic.converted(
                Money(.one, currency: currency), to: run.read.reportingCurrency,
                rates: run.read.records.rates, asOf: run.read.cutoff)
        else { throw DomainValidationError.currencyMismatch }
        return factor
    }

    private func assignment(_ request: FundingRequest, suggested: Money) throws -> FundingAssignment? {
        guard suggested.isPositive else { return nil }
        guard let target = run.read.records.targets.first(where: { $0.id == request.target.id }) else {
            throw DomainValidationError.missingReference("funding target")
        }
        let protected = request.protected || target.definition.purpose == .protectedReserve
        let currency =
            target.definition.target?.currency ?? target.definition.minimumReserve?.currency
            ?? suggested.currency
        if currency == suggested.currency {
            return try FundingAssignment(money: suggested, source: request.source, protected: protected)
        }
        guard
            let rate = run.read.records.rates.first(where: {
                $0.pair.source == suggested.currency && $0.pair.destination == currency
            })
        else { throw DomainValidationError.currencyMismatch }
        return try FundingAssignment(
            money: suggested, source: request.source, protected: protected,
            targetEstimate: MoneyCalculations.converted(suggested, using: rate).money, exchangeRate: rate)
    }
}
