public enum FundingGap: Hashable, Sendable {
    case balance(ScopedReference<AccountUnit>)
    case ineligibleSource(ScopedReference<AccountUnit>)
    case conversion(CurrencyPair)
}

public struct FundingBacking: Hashable, Sendable {
    public let unit: ScopedReference<AccountUnit>
    public let balance: Money
    public let reportingAmount: ExactRational
}

public struct FundingRun: Hashable, Sendable {
    public let read: FundingRead
    public let backing: [FundingBacking]
    public let excludedUnits: [ScopedReference<AccountUnit>]
    public let outstanding: [EntityID<FundingAllocation>: Money]
    public let actualCoverage: [FundingActualCoverage]
    public let gaps: Set<FundingGap>
    public let inactiveConsumption: Set<ScopedReference<EventComponent>>
    public let netCash: ExactQuantity
    public let available: Money
    public let deficit: Money
    public let assigned: Money
    public let unassigned: Money
    public let shortage: Money
    public let exactShortage: ExactQuantity
    let exactUnassigned: ExactRational
    let sourceRemaining: [ScopedReference<AccountUnit>: ExactRational]
    let uncountedCoverIsShort: Bool

    public var isComplete: Bool { gaps.isEmpty }

    public func lacksOnlyRates(outside currencies: Set<Currency>) -> Bool {
        !uncountedCoverIsShort
            && gaps.allSatisfy {
                guard case .conversion(let pair) = $0 else { return false }
                return !currencies.contains(pair.source)
            }
    }

    public func requireCurrent(_ basis: CalculationReadBasis) throws {
        guard read.basis == basis else { throw DomainValidationError.conflict }
    }
}

public enum FundingEngine {
    public static func evaluate(read: FundingRead, currentReadBasis: CalculationReadBasis) throws -> FundingRun {
        guard read.basis == currentReadBasis else { throw DomainValidationError.conflict }
        var state = FundingBackingState(read: read)
        try state.resolveBalances()
        try state.resolveAllocations()
        let available = FundingArithmetic.positive(state.net)
        let deficit = try state.net.isNegative ? state.net.negated() : .zero
        let unassigned = try available.subtracting(state.assigned)
        let shortage = try state.shortage(unassigned: unassigned)
        return try FundingRun(
            read: read, backing: state.backing, excludedUnits: state.excluded, outstanding: state.outstanding,
            actualCoverage: state.actualCoverage,
            gaps: state.gaps, inactiveConsumption: state.inactiveConsumption,
            netCash: ExactQuantity(value: state.net, unit: .money(read.reportingCurrency)),
            available: FundingArithmetic.money(available, currency: read.reportingCurrency, rounding: .floor),
            deficit: FundingArithmetic.money(deficit, currency: read.reportingCurrency),
            assigned: FundingArithmetic.money(state.assigned, currency: read.reportingCurrency),
            unassigned: FundingArithmetic.money(
                FundingArithmetic.positive(unassigned), currency: read.reportingCurrency, rounding: .floor),
            shortage: FundingArithmetic.money(shortage, currency: read.reportingCurrency, rounding: .ceiling),
            exactShortage: ExactQuantity(value: shortage, unit: .money(read.reportingCurrency)),
            exactUnassigned: FundingArithmetic.positive(unassigned), sourceRemaining: state.sources,
            uncountedCoverIsShort: state.uncountedCoverIsShort)
    }
}
