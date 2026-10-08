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
        for amount in available.values { try PlanningValidation.nonnegative(amount) }
        let coverageByObligation = Dictionary(grouping: records.coverage, by: { $0.obligation.id })
        for obligation in records.obligations where obligation.metadata.state.hasFinancialEffect {
            let reference = ScopedReference(spaceID: basis.spaceID, id: obligation.id)
            let settlement = records.settlements[reference] ?? .init()
            _ = try obligation.remaining(
                after: coverageByObligation[obligation.id] ?? [],
                waived: settlement.waived, cancelled: settlement.cancelled)
        }
        let actualDates = Dictionary(
            uniqueKeysWithValues: ledger.events.flatMap { event in
                event.components.map { (ScopedReference(spaceID: basis.spaceID, id: $0.id), event.dates.financialDate) }
            })
        let calendar = try records.obligations.map { obligation in
            let reference = ScopedReference(spaceID: basis.spaceID, id: obligation.id)
            let coverage = coverageByObligation[obligation.id] ?? []
            let used = Dictionary(
                coverage.compactMap { link in available[link.actualComponent].map { (link.actualComponent, $0) } },
                uniquingKeysWith: { first, _ in first })
            return try ObligationCalendar.status(
                obligation: obligation, coverage: coverage,
                actuals: CalendarActuals(available: used, dates: actualDates),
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
        let obligationsByID = Dictionary(
            records.obligations.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let movementsByComponent = Dictionary(grouping: ledger.events.flatMap(\.movements), by: \.component)
        let sides = CoverageSides(ledger: ledger)
        for coverage in records.coverage where coverage.metadata.state.hasFinancialEffect {
            guard effective.contains(coverage.actualComponent.id) else {
                throw DomainValidationError.invalidState("active coverage without active actual")
            }
            guard obligations.contains(coverage.obligation.id) else {
                throw DomainValidationError.invalidState("active coverage without active obligation")
            }
            try direction(coverage, obligations: obligationsByID, movements: movementsByComponent, sides: sides)
        }
    }

    private static func direction(
        _ coverage: PaidCoverage, obligations: [EntityID<Obligation>: Obligation],
        movements: [ScopedReference<EventComponent>: [AccountMovement]], sides: CoverageSides
    ) throws {
        guard let obligation = obligations[coverage.obligation.id] else {
            throw DomainValidationError.missingReference("coverage obligation")
        }
        let linked = try sides.payerSide(
            of: movements[coverage.actualComponent] ?? [], component: coverage.actualComponent)
        let payable = obligation.terms.direction == .payable
        guard !linked.isEmpty, linked.allSatisfy({ payable ? $0.amount.isNegative : $0.amount.isPositive }) else {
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

/// The movements of a covering component that decide its direction. A balanced debt or transfer principal
/// component moves value between two sides. The movements on credit accounts are its counter side, so they are
/// left out. Every other component keeps all its movements.
private struct CoverageSides {
    private let creditUnits: Set<ScopedReference<AccountUnit>>
    private let purposes: [ScopedReference<EventComponent>: ComponentPurpose]

    init(ledger: LedgerBook) {
        let creditAccounts = Set(ledger.accounts.filter { $0.type == .credit }.map(\.id))
        creditUnits = Set(
            ledger.units.filter { creditAccounts.contains($0.account.id) }
                .map { ScopedReference(spaceID: ledger.spaceID, id: $0.id) })
        purposes = Dictionary(
            ledger.events.flatMap(\.components).map {
                (ScopedReference(spaceID: ledger.spaceID, id: $0.id), $0.purpose)
            },
            uniquingKeysWith: { first, _ in first })
    }

    func payerSide(
        of movements: [AccountMovement], component: ScopedReference<EventComponent>
    ) throws -> [AccountMovement] {
        guard let purpose = purposes[component], [.debtPrincipal, .transferPrincipal].contains(purpose),
            try isBalanced(movements)
        else { return movements }
        return movements.filter { !creditUnits.contains($0.accountUnit) }
    }

    private func isBalanced(_ movements: [AccountMovement]) throws -> Bool {
        for group in Dictionary(grouping: movements, by: { $0.amount.currency }).values {
            guard try PlanningValidation.total(group.map(\.amount), currency: group[0].amount.currency).isZero else {
                return false
            }
        }
        return !movements.isEmpty
    }
}
