public struct ForecastAssumption: Hashable, DomainEntity {
    public static let stableTag = "ForecastAssumption"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let money: Money?
    public let date: FinancialDate?
    public let replacedBy: ScopedReference<Obligation>?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, money: Money?, date: FinancialDate?,
        replacedBy: ScopedReference<Obligation>? = nil
    ) throws {
        try money?.requireNonzero()
        try money?.requireEntryPrecision()
        try replacedBy?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.money = money
        self.date = date
        self.replacedBy = replacedBy
    }
}

public struct ForecastRecords: Hashable, Sendable {
    public var accounts: [Account] = []
    public var units: [AccountUnit] = []
    public var startingBalances: [ScopedReference<AccountUnit>: BalanceBasis] = [:]
    public var futureOpenings: [ScopedReference<AccountUnit>: AccountOpening] = [:]
    public var events: [LedgerEvent] = []
    public var obligations: [Obligation] = []
    public var coverage: [PaidCoverage] = []
    public var settlements: [ScopedReference<Obligation>: ObligationSettlement] = [:]
    public var assumptions: [ForecastAssumption] = []
    public var rates: [ExchangeRateBasis] = []

    public init() {}

    func hasBalance(_ unit: ScopedReference<AccountUnit>, on day: FinancialDate) -> Bool {
        if let opening = futureOpenings[unit] { return opening.date <= day }
        if case .anchored = startingBalances[unit] { return true }
        return false
    }

    func validate(spaceID: SpaceID, cutoff: FinancialDate) throws {
        try PlanningValidation.unique(accounts.map(\.id))
        try AccountUnit.validateUnique(units)
        try PlanningValidation.unique(events.map(\.id))
        try PlanningValidation.unique(events.flatMap(\.components).map(\.id))
        try PlanningValidation.unique(obligations.map(\.id))
        try PlanningValidation.unique(coverage.map(\.id))
        try PlanningValidation.unique(assumptions.map(\.id))
        let metadata =
            accounts.map(\.metadata) + units.map(\.metadata) + events.map(\.metadata)
            + obligations.map(\.metadata) + coverage.map(\.metadata) + assumptions.map(\.metadata)
        for item in metadata { try item.require(spaceID: spaceID) }
        let accountIDs = Set(accounts.map(\.id))
        guard units.allSatisfy({ accountIDs.contains($0.account.id) }) else {
            throw DomainValidationError.missingReference("forecast unit account")
        }
        let unitIndex = Dictionary(uniqueKeysWithValues: units.map { ($0.id, $0) })
        try PlanningValidation.unique(futureOpenings.values.map(\.id))
        for (reference, opening) in futureOpenings {
            try opening.metadata.require(spaceID: spaceID)
            guard opening.accountUnit == reference, let unit = unitIndex[reference.id] else {
                throw DomainValidationError.missingReference("forecast opening unit")
            }
            guard opening.date > cutoff, opening.metadata.state.hasFinancialEffect,
                unit.metadata.state.hasFinancialEffect, startingBalances[reference] == .unknownBeforeOpening
            else { throw DomainValidationError.invalidState("forecast opening basis") }
            try opening.amount.require(currency: unit.currency)
        }
        for reference in startingBalances.keys { try reference.require(spaceID: spaceID) }
        for reference in settlements.keys { try reference.require(spaceID: spaceID) }
        try FundingArithmetic.validateRates(rates)
    }
}

public struct ForecastRead: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let cutoff: FinancialDate
    public let horizon: FinancialDateRange
    public let reportingCurrency: Currency
    public let balanceFloor: Money
    public let records: ForecastRecords

    public init(
        basis: CalculationReadBasis, cutoff: FinancialDate, horizon: FinancialDateRange,
        reportingCurrency: Currency, records: ForecastRecords = ForecastRecords(), balanceFloor: Money? = nil
    ) throws {
        guard horizon.start >= cutoff, horizon.start.days(to: horizon.end) <= 36_600 else {
            throw DomainValidationError.outOfRange("forecast horizon")
        }
        let floor = balanceFloor ?? Money(.zero, currency: reportingCurrency)
        try floor.require(currency: reportingCurrency)
        try floor.requireEntryPrecision()
        try records.validate(spaceID: basis.spaceID, cutoff: cutoff)
        guard records.rates.allSatisfy({ $0.provenance.date <= cutoff }) else {
            throw DomainValidationError.outOfRange("future forecast rate")
        }
        self.basis = basis
        self.cutoff = cutoff
        self.horizon = horizon
        self.reportingCurrency = reportingCurrency
        self.balanceFloor = floor
        self.records = records
    }
}
