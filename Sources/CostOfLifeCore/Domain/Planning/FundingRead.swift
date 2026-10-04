public struct FundingRead: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let cutoff: FinancialDate
    public let reportingCurrency: Currency
    public let records: FundingRecords

    public init(
        basis: CalculationReadBasis, cutoff: FinancialDate, reportingCurrency: Currency,
        records: FundingRecords = FundingRecords()
    ) throws {
        try records.validate(spaceID: basis.spaceID)
        self.basis = basis
        self.cutoff = cutoff
        self.reportingCurrency = reportingCurrency
        self.records = records
    }
}

public struct FundingRecords: Hashable, Sendable {
    public var accounts: [Account] = []
    public var units: [AccountUnit] = []
    public var balances: [ScopedReference<AccountUnit>: BalanceBasis] = [:]
    public var targets: [FundingTarget] = []
    public var allocations: [FundingAllocation] = []
    public var uses: [FundingUse] = []
    public var events: [LedgerEvent] = []
    public var rates: [ExchangeRateBasis] = []
    public var consumptionRates: [EntityID<FundingUse>: ExchangeRateBasis] = [:]
    public var reassignments: [FundingReassignment] = []

    public init() {}

    func validate(spaceID: SpaceID) throws {
        try PlanningValidation.unique(accounts.map(\.id))
        try AccountUnit.validateUnique(units)
        try PlanningValidation.unique(targets.map(\.id))
        try PlanningValidation.unique(allocations.map(\.id))
        try PlanningValidation.unique(uses.map(\.id))
        try PlanningValidation.unique(events.map(\.id))
        let metadata =
            accounts.map(\.metadata) + units.map(\.metadata) + targets.map(\.metadata)
            + allocations.map(\.metadata) + uses.map(\.metadata) + events.map(\.metadata)
        for item in metadata { try item.require(spaceID: spaceID) }
        for reference in balances.keys { try reference.require(spaceID: spaceID) }
        try FundingArithmetic.validateRates(rates)
    }
}
