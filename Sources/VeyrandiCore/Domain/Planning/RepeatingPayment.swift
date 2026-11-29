import Foundation

public struct RepeatingPayment: DomainEntity, Hashable, Sendable {
    public static let stableTag = "RepeatingPayment"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let rule: ScopedReference<RecurrenceRule>
    public let lastDay: FinancialDate?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, rule: ScopedReference<RecurrenceRule>,
        lastDay: FinancialDate? = nil
    ) throws {
        try rule.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.rule = rule
        self.lastDay = lastDay
    }
}

public struct RepeatingPaymentTerms: Hashable, Sendable {
    public let recurrence: AnchoredRecurrenceTerms
    public let amount: Money
    public let isEstimate: Bool
    public let account: ScopedReference<AccountUnit>
    public let category: ScopedReference<Category>?
    public let note: String?

    public init(
        recurrence: AnchoredRecurrenceTerms, amount: Money, isEstimate: Bool, account: ScopedReference<AccountUnit>,
        category: ScopedReference<Category>?, note: String?
    ) throws {
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        let space = recurrence.terms.metadata.spaceID
        try account.require(spaceID: space)
        try category?.require(spaceID: space)
        self.recurrence = recurrence
        self.amount = amount
        self.isEstimate = isEstimate
        self.account = account
        self.category = category
        self.note = note
    }
}

public struct RepeatingPaymentPlan: Hashable, Sendable {
    public let payment: RepeatingPayment
    public let rule: RecurrenceRule
    public let terms: [RepeatingPaymentTerms]
    public let overrides: [CalendarOverride]
    public let occurrences: [Occurrence]
    public let obligations: [Obligation]
    public let coverage: [PaidCoverage]

    public init(
        payment: RepeatingPayment, rule: RecurrenceRule, terms: [RepeatingPaymentTerms],
        overrides: [CalendarOverride] = [], occurrences: [Occurrence] = [], obligations: [Obligation] = [],
        coverage: [PaidCoverage] = []
    ) throws {
        let space = payment.metadata.spaceID
        try rule.metadata.require(spaceID: space)
        guard payment.rule.id == rule.id, !terms.isEmpty else {
            throw DomainValidationError.invalidValue("repeating payment rule")
        }
        try ObligationCalendar.validateExpansion(
            rule: rule, terms: terms.map(\.recurrence), existing: occurrences, overrides: overrides, limit: 10000)
        try Self.requireOverrideCurrencies(overrides, terms: terms)
        try Self.requireRecords(obligations: obligations, coverage: coverage, occurrences: occurrences, space: space)
        self.payment = payment
        self.rule = rule
        self.terms = terms
        self.overrides = overrides
        self.occurrences = occurrences
        self.obligations = obligations
        self.coverage = coverage
    }

    private static func requireOverrideCurrencies(
        _ overrides: [CalendarOverride], terms: [RepeatingPaymentTerms]
    ) throws {
        for override in overrides {
            guard let amount = override.amount else { continue }
            let owners = terms.filter { $0.recurrence.terms.effective.contains(override.key.slot) }
            guard owners.isEmpty || owners.contains(where: { $0.amount.currency == amount.currency }) else {
                throw DomainValidationError.currencyMismatch
            }
        }
    }

    private static func requireRecords(
        obligations: [Obligation], coverage: [PaidCoverage], occurrences: [Occurrence], space: SpaceID
    ) throws {
        try PlanningValidation.unique(obligations.map(\.id))
        try PlanningValidation.unique(coverage.map(\.id))
        let obligationIDs = Set(obligations.map(\.id))
        for value in obligations {
            try value.metadata.require(spaceID: space)
            guard value.terms.direction == .payable, value.terms.owner == .independent else {
                throw DomainValidationError.invalidValue("repeating payment obligation")
            }
        }
        for value in coverage {
            try value.metadata.require(spaceID: space)
            guard obligationIDs.contains(value.obligation.id) else {
                throw DomainValidationError.missingReference("repeating payment coverage")
            }
        }
        for occurrence in occurrences {
            switch occurrence.outcome {
            case .obligation(let reference):
                guard obligationIDs.contains(reference.id) else {
                    throw DomainValidationError.missingReference("repeating payment obligation")
                }
            case .actual: break
            default: throw DomainValidationError.invalidValue("repeating payment outcome")
            }
        }
    }

    public var currentTerms: RepeatingPaymentTerms? {
        let usable = terms(startingBy: payment.lastDay)
        return usable.max { $0.recurrence.terms.effective.start < $1.recurrence.terms.effective.start }
    }

    private func terms(startingBy last: FinancialDate?) -> [RepeatingPaymentTerms] {
        guard let last else { return terms }
        let usable = terms.filter { $0.recurrence.terms.effective.start <= last }
        return usable.isEmpty ? terms : usable
    }

    public static func paidCoverage(
        in plans: [RepeatingPaymentPlan], events: [LedgerEvent]
    ) throws -> [EntityID<PaidCoverage>: Money] {
        var left: [EntityID<EventComponent>: Money] = [:]
        for event in events where event.metadata.state.hasFinancialEffect {
            for component in event.components { left[component.id] = component.amount }
        }
        let links = plans.flatMap(\.coverage)
            .filter { $0.metadata.state.hasFinancialEffect }
            .sorted {
                $0.metadata.createdAt == $1.metadata.createdAt
                    ? $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
                    : $0.metadata.createdAt < $1.metadata.createdAt
            }
        var result: [EntityID<PaidCoverage>: Money] = [:]
        for link in links {
            guard let available = left[link.actualComponent.id], available.amount > .zero,
                available.currency == link.amounts.actualMoney.currency
            else { continue }
            let paid = available.amount < link.amounts.actualMoney.amount ? available : link.amounts.actualMoney
            left[link.actualComponent.id] = try available.subtracting(paid)
            result[link.id] = paid
        }
        return result
    }

    public static func usedAmount(
        of component: EventComponent, event: LedgerEvent, in plans: [RepeatingPaymentPlan]
    ) throws -> Money {
        var used = Money(.zero, currency: component.amount.currency)
        guard event.metadata.state.hasFinancialEffect else { return used }
        for plan in plans {
            for occurrence in plan.occurrences where occurrence.metadata.state.hasFinancialEffect {
                if case .actual(let reference) = occurrence.outcome, reference.id == event.id {
                    used = try used.adding(component.amount)
                }
            }
            for value in plan.coverage
            where value.metadata.state.hasFinancialEffect && value.actualComponent.id == component.id
                && value.amounts.actualMoney.currency == used.currency
            {
                used = try used.adding(value.amounts.actualMoney)
            }
        }
        return used
    }
}

extension LedgerBook {
    func validateRepeatingPayments() throws {
        let owners = planning.repeatingPayments
        try PlanningValidation.unique(owners.map(\.payment.id))
        try PlanningValidation.unique(owners.map(\.rule.id))
        try PlanningValidation.unique(owners.flatMap { $0.terms.map(\.recurrence.terms.id) })
        try PlanningValidation.unique(owners.flatMap { $0.occurrences.map(\.id) })
        try PlanningValidation.unique(owners.flatMap { $0.obligations.map(\.id) })
        try PlanningValidation.unique(owners.flatMap { $0.coverage.map(\.id) })
        let unitCurrencies = Dictionary(units.map { ($0.id, $0.currency) }, uniquingKeysWith: { first, _ in first })
        let categoryIDs = Set(catalog.categories.map(\.id))
        for owner in owners {
            try owner.payment.metadata.require(spaceID: spaceID)
            for terms in owner.terms {
                guard let currency = unitCurrencies[terms.account.id] else {
                    throw DomainValidationError.missingReference("repeating payment account")
                }
                try terms.amount.require(currency: currency)
                if let category = terms.category, !categoryIDs.contains(category.id) {
                    throw DomainValidationError.missingReference("repeating payment category")
                }
            }
        }
    }
}
