public enum DepositDayCount: String, Hashable, Sendable {
    case actual365, actual360, thirty360ISDA, thirtyE360, thirtyU360
}
public enum DepositInterest: Hashable, Sendable { case simple, compound(capitalization: RecurrenceSchedule) }
public enum EarlyWithdrawal: Hashable, Sendable {
    case prohibited, allowed, fee(Money), replacementAnnualRate(ExactDecimal)
}

public struct DepositPolicy: Hashable, Sendable {
    public let annualRate: ExactDecimal
    public let interest: DepositInterest
    public let dayCount: DepositDayCount
    public let userTaxRate: ExactDecimal
    public let earlyWithdrawal: EarlyWithdrawal

    public init(
        annualRate: ExactDecimal, interest: DepositInterest = .simple, dayCount: DepositDayCount = .actual365,
        userTaxRate: ExactDecimal = .zero, earlyWithdrawal: EarlyWithdrawal = .allowed
    ) throws {
        guard !annualRate.isNegative else { throw DomainValidationError.outOfRange("deposit rate") }
        try PlanningValidation.fraction(userTaxRate)
        if case .compound(let schedule) = interest {
            try schedule.validate()
            if dayCount == .thirtyU360 {
                switch schedule {
                case .daily, .weekly, .interval: throw DomainValidationError.invalidValue("30U/360 capitalization")
                case .monthly, .yearly: break
                }
            }
        }
        switch earlyWithdrawal {
        case .prohibited, .allowed: break
        case .fee(let money): try PlanningValidation.nonnegative(money)
        case .replacementAnnualRate(let rate):
            guard !rate.isNegative else { throw DomainValidationError.outOfRange("early-close rate") }
        }
        self.annualRate = annualRate
        self.interest = interest
        self.dayCount = dayCount
        self.userTaxRate = userTaxRate
        self.earlyWithdrawal = earlyWithdrawal
    }
}

public struct DepositAgreement: DomainEntity, Hashable, Sendable {
    public static let stableTag = "DepositAgreement"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let accountUnit: ScopedReference<AccountUnit>
    public let principal: Money
    public let receivedInterest: [ScopedReference<EventComponent>]

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, accountUnit: ScopedReference<AccountUnit>,
        principal: Money, receivedInterest: [ScopedReference<EventComponent>] = []
    ) throws {
        try accountUnit.require(spaceID: metadata.spaceID)
        try principal.requirePositive()
        try PlanningValidation.unique(receivedInterest)
        for reference in receivedInterest { try reference.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.accountUnit = accountUnit
        self.principal = principal
        self.receivedInterest = receivedInterest
    }
}

extension DepositAgreement {
    /// Checks that each received-interest link names an active interest component of the supplied events,
    /// and that the event of that component is dated inside `range`, the dates of the deposit.
    public func validateReceivedInterest(_ events: [LedgerEvent], within range: FinancialDateRange) throws {
        let holders = Dictionary(
            events.flatMap { event in event.components.map { ($0.id, event) } }, uniquingKeysWith: { first, _ in first }
        )
        for reference in receivedInterest {
            guard let event = holders[reference.id],
                let component = event.components.first(where: { $0.id == reference.id })
            else {
                throw DomainValidationError.missingReference("deposit received interest")
            }
            try event.metadata.require(spaceID: metadata.spaceID)
            try component.metadata.require(spaceID: metadata.spaceID)
            guard component.purpose == .interest, component.metadata.state.hasFinancialEffect,
                event.metadata.state.hasFinancialEffect
            else {
                throw DomainValidationError.invalidValue("deposit received interest")
            }
            guard range.contains(event.dates.financialDate) else {
                throw DomainValidationError.outOfRange("deposit received interest date")
            }
        }
    }
}

public struct DepositTerms: DomainEntity, Hashable, Sendable {
    public static let stableTag = "DepositTerms"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let agreement: ScopedReference<DepositAgreement>
    public let effective: FinancialDateRange
    public let policy: DepositPolicy

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, agreement: ScopedReference<DepositAgreement>,
        effective: FinancialDateRange, policy: DepositPolicy
    ) throws {
        try agreement.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.agreement = agreement
        self.effective = effective
        self.policy = policy
    }
}
