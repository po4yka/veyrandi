public struct FinancialPlanningRecords: Hashable, Sendable {
    public var obligations: [Obligation] = []
    public var coverage: [PaidCoverage] = []
    public var settlements: [ScopedReference<Obligation>: ObligationSettlement] = [:]
    public var funding: FundingRecords = FundingRecords()

    public init() {}
}

public struct FinancialPlanningRead: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let records: FinancialPlanningRecords

    public init(basis: CalculationReadBasis, records: FinancialPlanningRecords) {
        self.basis = basis
        self.records = records
    }
}

public struct FinancialPlanningEvaluation: Hashable, Sendable {
    public let ledgerRead: FinancialEngineRead
    public let planningRead: FinancialPlanningRead
    public let calendar: [ObligationCalendarItem]
    public let funding: FundingRun

    public func requireCurrent(_ basis: CalculationReadBasis) throws {
        guard ledgerRead.basis == basis else { throw DomainValidationError.conflict }
    }
}

extension FinancialEngineRead {
    /// Validate linked records against a proposed ledger before an adapter commits it.
    public func validatePlanning(
        read: FinancialPlanningRead, cutoff: FinancialDate, reportingCurrency: Currency,
        currentReadBasis: CalculationReadBasis
    ) throws -> FinancialPlanningEvaluation {
        guard basis == currentReadBasis, read.basis == basis else { throw DomainValidationError.conflict }
        let records = read.records
        try PlanningReadValidation.identities(records, spaceID: basis.spaceID)
        try PlanningReadValidation.effects(records, ledger: ledger)
        let available = Dictionary(
            uniqueKeysWithValues: ledger.events.flatMap { $0.components }.map {
                (ScopedReference(spaceID: basis.spaceID, id: $0.id), $0.amount)
            })
        try CoverageValidation.validateActualCoverage(records.coverage, available: available)
        for obligation in records.obligations where obligation.metadata.state.hasFinancialEffect {
            let reference = ScopedReference(spaceID: basis.spaceID, id: obligation.id)
            let settlement = records.settlements[reference] ?? .init()
            _ = try obligation.remaining(
                after: records.coverage.filter { $0.obligation.id == obligation.id },
                waived: settlement.waived, cancelled: settlement.cancelled)
        }
        let actualDates = Dictionary(
            uniqueKeysWithValues: ledger.events.flatMap { event in
                event.components.map { (ScopedReference(spaceID: basis.spaceID, id: $0.id), event.dates.financialDate) }
            })
        let calendar = try records.obligations.map { obligation in
            let reference = ScopedReference(spaceID: basis.spaceID, id: obligation.id)
            return try ObligationCalendar.status(
                obligation: obligation, coverage: records.coverage,
                actuals: CalendarActuals(available: available, dates: actualDates),
                settlement: records.settlements[reference] ?? .init(), asOf: cutoff)
        }
        let captured = try fundingRead(cutoff: cutoff, reportingCurrency: reportingCurrency, records: records.funding)
        let funding = try FundingEngine.evaluate(read: captured, currentReadBasis: basis)
        return FinancialPlanningEvaluation(ledgerRead: self, planningRead: read, calendar: calendar, funding: funding)
    }
}

enum PlanningReadValidation {
    static func effects(_ records: FinancialPlanningRecords, ledger: LedgerBook) throws {
        let effective = Set(
            ledger.events.filter { $0.metadata.state.hasFinancialEffect }.flatMap { $0.components.map(\.id) })
        let obligations = Set(records.obligations.filter { $0.metadata.state.hasFinancialEffect }.map(\.id))
        for coverage in records.coverage where coverage.metadata.state.hasFinancialEffect {
            guard effective.contains(coverage.actualComponent.id) else {
                throw DomainValidationError.invalidState("active coverage without active actual")
            }
            guard obligations.contains(coverage.obligation.id) else {
                throw DomainValidationError.invalidState("active coverage without active obligation")
            }
            try direction(coverage, records: records, ledger: ledger)
        }
    }

    private static func direction(
        _ coverage: PaidCoverage, records: FinancialPlanningRecords, ledger: LedgerBook
    ) throws {
        guard let obligation = records.obligations.first(where: { $0.id == coverage.obligation.id }) else {
            throw DomainValidationError.missingReference("coverage obligation")
        }
        let movements = ledger.events.flatMap(\.movements).filter { $0.component == coverage.actualComponent }
        let payable = obligation.terms.direction == .payable
        guard !movements.isEmpty, movements.allSatisfy({ payable ? $0.amount.isNegative : $0.amount.isPositive }) else {
            throw DomainValidationError.invalidValue("coverage actual direction")
        }
    }

    static func identities(_ records: FinancialPlanningRecords, spaceID: SpaceID) throws {
        try PlanningValidation.unique(records.obligations.map(\.id))
        try PlanningValidation.unique(records.coverage.map(\.id))
        for record in records.obligations { try record.metadata.require(spaceID: spaceID) }
        let obligationIDs = Set(records.obligations.map(\.id))
        for coverage in records.coverage {
            try coverage.metadata.require(spaceID: spaceID)
            guard obligationIDs.contains(coverage.obligation.id) else {
                throw DomainValidationError.missingReference("coverage obligation")
            }
        }
        for reference in records.settlements.keys {
            try reference.require(spaceID: spaceID)
            guard obligationIDs.contains(reference.id) else {
                throw DomainValidationError.missingReference("settlement obligation")
            }
        }
    }
}
