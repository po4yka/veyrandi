import Foundation

struct FundingBackingState {
    let read: FundingRead
    private let accounts: [EntityID<Account>: Account]
    private let units: [EntityID<AccountUnit>: AccountUnit]
    var backing: [FundingBacking] = []
    var excluded: [ScopedReference<AccountUnit>] = []
    var gaps: Set<FundingGap> = []
    var inactiveConsumption: Set<ScopedReference<EventComponent>> = []
    var net: ExactRational = .zero
    var assigned: ExactRational = .zero
    var sources: [ScopedReference<AccountUnit>: ExactRational] = [:]
    var outstanding: [EntityID<FundingAllocation>: Money] = [:]
    var actualCoverage: [FundingActualCoverage] = []
    var uncountedCover: [Currency: ExactRational] = [:]
    var uncountedSources: [ScopedReference<AccountUnit>: ExactRational] = [:]
    var uncountedCoverIsShort: Bool {
        uncountedCover.values.contains(where: \.isNegative) || uncountedSources.values.contains(where: \.isNegative)
    }
    private var factors: [Currency: ExactRational?] = [:]

    init(read: FundingRead) {
        self.read = read
        accounts = Dictionary(uniqueKeysWithValues: read.records.accounts.map { ($0.id, $0) })
        units = Dictionary(uniqueKeysWithValues: read.records.units.map { ($0.id, $0) })
    }

    mutating func resolveBalances() throws {
        let currencies =
            read.records.units.map(\.currency) + [read.reportingCurrency]
            + read.records.rates.flatMap { [$0.pair.source, $0.pair.destination] }
        try FundingArithmetic.validateCurrencies(currencies)
        for unit in read.records.units.sorted(by: { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }) {
            let reference = ScopedReference(spaceID: read.basis.spaceID, id: unit.id)
            guard let account = accounts[unit.account.id] else {
                throw DomainValidationError.missingReference("funding account")
            }
            guard eligible(account, unit: unit) else { excluded.append(reference); continue }
            guard case .anchored(let balance) = read.records.balances[reference] else {
                gaps.insert(.balance(reference)); continue
            }
            try balance.require(currency: unit.currency)
            guard let converted = try reportingValue(balance) else {
                gaps.insert(.conversion(CurrencyPair(source: unit.currency, destination: read.reportingCurrency)))
                uncountedCover[unit.currency] = try (uncountedCover[unit.currency] ?? .zero).adding(
                    ExactRational(balance.amount))
                uncountedSources[reference] = FundingArithmetic.positive(ExactRational(balance.amount))
                continue
            }
            net = try net.adding(converted)
            sources[reference] = FundingArithmetic.positive(ExactRational(balance.amount))
            backing.append(FundingBacking(unit: reference, balance: balance, reportingAmount: converted))
        }
    }

    private func reportingValue(_ money: Money) throws -> ExactRational? {
        if money.isZero { return .zero }
        return try FundingArithmetic.converted(
            money, to: read.reportingCurrency, rates: read.records.rates, asOf: read.cutoff)
    }

    private func eligible(_ account: Account, unit: AccountUnit) -> Bool {
        account.metadata.state.isActive && unit.metadata.state.isActive && account.inclusion.liquidFunding
    }

    func shortage(unassigned: ExactRational) throws -> ExactRational {
        let pool = try unassigned.isNegative ? unassigned.negated() : .zero
        var sourceShortage: ExactRational = .zero
        for (reference, capacity) in sources where capacity.isNegative {
            guard let unit = units[reference.id],
                let factor = try FundingArithmetic.converted(
                    Money(.one, currency: unit.currency), to: read.reportingCurrency, rates: read.records.rates,
                    asOf: read.cutoff)
            else { continue }
            sourceShortage = try sourceShortage.adding(capacity.negated().multiplied(by: factor))
        }
        return try pool.compared(to: sourceShortage) == .orderedAscending ? sourceShortage : pool
    }

    mutating func resolveAllocations() throws {
        let resolution = try FundingUseResolution.effective(in: read)
        actualCoverage = resolution.coverage
        inactiveConsumption = resolution.inactive
        let targets = Set(read.records.targets.map(\.id))
        let recorded = Dictionary(grouping: read.records.uses, by: \.allocation.id)
        let effective = Dictionary(grouping: resolution.uses, by: \.allocation.id)
        var reserved: [ReserveGroup: ExactRational] = [:]
        for allocation in read.records.allocations where allocation.metadata.state.hasFinancialEffect {
            guard targets.contains(allocation.target.id) else {
                throw DomainValidationError.missingReference("funding target")
            }
            let uses = recorded[allocation.id] ?? []
            let applied = effective[allocation.id] ?? []
            var remaining = try allocation.remaining(after: uses)
            if applied.count != uses.count(where: \.metadata.state.hasFinancialEffect) {
                remaining = try allocation.remaining(after: applied)
            }
            outstanding[allocation.id] = remaining
            if remaining.isZero { continue }
            guard let group = try reserveGroup(remaining, source: allocation.assignment.source) else { continue }
            reserved[group] = try (reserved[group] ?? .zero).adding(ExactRational(remaining.amount))
        }
        for (group, amount) in reserved {
            guard let factor = try reportingFactor(group.currency) else { continue }
            assigned = try assigned.adding(amount.multiplied(by: factor))
            if case .accountUnit(let reference) = group.source, let available = sources[reference] {
                sources[reference] = try available.subtracting(amount)
            }
        }
    }

    private mutating func reserveGroup(_ remaining: Money, source: FundingSource) throws -> ReserveGroup? {
        guard try reportingFactor(remaining.currency) != nil else {
            gaps.insert(.conversion(CurrencyPair(source: remaining.currency, destination: read.reportingCurrency)))
            let amount = ExactRational(remaining.amount)
            uncountedCover[remaining.currency] = try (uncountedCover[remaining.currency] ?? .zero).subtracting(amount)
            if case .accountUnit(let reference) = source {
                let known = units[reference.id]?.currency == remaining.currency
                let available = known ? uncountedSources[reference] ?? .zero : .zero
                uncountedSources[reference] = try available.subtracting(amount)
            }
            return nil
        }
        if case .accountUnit(let reference) = source {
            guard let unit = units[reference.id] else {
                throw DomainValidationError.missingReference("funding source")
            }
            try remaining.require(currency: unit.currency)
            if sources[reference] == nil {
                gaps.insert(excluded.contains(reference) ? .ineligibleSource(reference) : .balance(reference))
            }
        }
        return ReserveGroup(currency: remaining.currency, source: source)
    }

    private mutating func reportingFactor(_ currency: Currency) throws -> ExactRational? {
        if let known = factors[currency] { return known }
        let factor = try FundingArithmetic.converted(
            Money(.one, currency: currency), to: read.reportingCurrency, rates: read.records.rates, asOf: read.cutoff)
        factors.updateValue(factor, forKey: currency)
        return factor
    }
}

private struct ReserveGroup: Hashable {
    let currency: Currency
    let source: FundingSource
}
