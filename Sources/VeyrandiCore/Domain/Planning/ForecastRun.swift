public enum ForecastGap: Hashable, Sendable {
    case balance(ScopedReference<AccountUnit>)
    case conversion(CurrencyPair)
    case assumptionAmount(ScopedReference<ForecastAssumption>)
    case assumptionDate(ScopedReference<ForecastAssumption>)
    case replacement(ScopedReference<Obligation>)
    case coverageActual(ScopedReference<EventComponent>)
    case coveredOutsideHorizon(ScopedReference<Obligation>, ScopedReference<EventComponent>)
}

public enum ForecastSource: Hashable, Sendable {
    case movement(ScopedReference<AccountMovement>)
    case obligation(ScopedReference<Obligation>)
    case assumption(ScopedReference<ForecastAssumption>)
}

public struct ForecastFlow: Hashable, Sendable {
    public let source: ForecastSource
    public let date: FinancialDate
    public let originalDate: FinancialDate
    public let money: Money
    public let accountUnit: ScopedReference<AccountUnit>?
}

public struct ForecastPoint: Hashable, Sendable {
    public let coverage: CalculationCoverage
    public let date: FinancialDate
    public let balance: ExactQuantity
    public let deficit: ExactQuantity
    public let floorShortage: ExactQuantity
}

public struct ForecastCurrencyPath: Hashable, Sendable {
    public let currency: Currency
    public let initial: ExactQuantity
    public let points: [ForecastPoint]
    public let minimum: ExactQuantity
    public let coverage: CalculationCoverage
}

public struct ForecastRun: Hashable, Sendable {
    public let read: ForecastRead
    public let flows: [ForecastFlow]
    public let gaps: Set<ForecastGap>
    public let currencyPaths: [ForecastCurrencyPath]
    public let reportingPath: ForecastCurrencyPath
    public var isComplete: Bool { gaps.isEmpty }

    public static func evaluate(read: ForecastRead, currentReadBasis: CalculationReadBasis) throws -> Self {
        guard read.basis == currentReadBasis else { throw DomainValidationError.conflict }
        var state = ForecastRunState(read: read)
        try state.captureBalances()
        try state.captureActuals()
        try state.captureObligations()
        try state.captureAssumptions()
        let flows = state.flows.sorted {
            if $0.date != $1.date { return $0.date < $1.date }
            return $0.source.order < $1.source.order
        }
        var paths = ForecastRunPaths(read: read, gaps: state.gaps)
        let result = try paths.build(initial: state.initial, flows: flows)
        return Self(
            read: read, flows: flows, gaps: state.gaps.union(paths.gaps), currencyPaths: result.currencies,
            reportingPath: result.reporting)
    }

    public func requireCurrent(_ basis: CalculationReadBasis) throws {
        guard read.basis == basis else { throw DomainValidationError.conflict }
    }
}
