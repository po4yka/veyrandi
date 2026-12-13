public import Foundation
public import VeyrandiCore

public enum NativePlanCostFrequency: String, Hashable, Sendable, CaseIterable { case once, monthly, yearly }

public struct NativePlanCost: Hashable, Sendable, Identifiable {
    public var id: EntityID<CostComponent>
    public var name: String
    public var kind: CostKind
    public var required: Bool
    public var quantity: Int
    public var price: Money?
    public var includedInPrice: Bool
    public var frequency: NativePlanCostFrequency

    public init(
        id: EntityID<CostComponent> = .init(), name: String, kind: CostKind = .item, required: Bool = true,
        quantity: Int = 1, price: Money?, includedInPrice: Bool = false, frequency: NativePlanCostFrequency = .once
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.required = required
        self.quantity = quantity
        self.price = price
        self.includedInPrice = includedInPrice
        self.frequency = frequency
    }
}

public enum NativePlanStageKind: String, Hashable, Sendable, CaseIterable { case deposit, payment, balance }

public struct NativePlanStage: Hashable, Sendable, Identifiable {
    public var id: EntityID<PaymentStage>
    public var name: String
    public var kind: NativePlanStageKind
    public var amount: Money
    public var dueDate: FinancialDate?
    public var refundable: Bool
    public var bookingNote: String?

    public init(
        id: EntityID<PaymentStage> = .init(), name: String, kind: NativePlanStageKind = .payment, amount: Money,
        dueDate: FinancialDate? = nil, refundable: Bool = false, bookingNote: String? = nil
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.amount = amount
        self.dueDate = dueDate
        self.refundable = refundable
        self.bookingNote = bookingNote
    }

    public var depositCost: EntityID<CostComponent> { .init(id.rawValue) }
}

public struct NativePlanOption: Hashable, Sendable, Identifiable {
    public var id: EntityID<PlanVariant>
    public var name: String
    public var costs: [NativePlanCost]

    public init(id: EntityID<PlanVariant> = .init(), name: String, costs: [NativePlanCost] = []) {
        self.id = id
        self.name = name
        self.costs = costs
    }
}

public enum NativePlanPaymentRole: String, Hashable, Sendable, CaseIterable {
    case payment
    case depositReturned
    case depositRetained
}

public struct NativePlanPayment: Hashable, Sendable, Identifiable {
    public let id: EntityID<PlanActualLink>
    public let event: EntityID<LedgerEvent>
    public let component: EntityID<EventComponent>
    public let amount: Money
    public let stage: EntityID<PaymentStage>?
    public let role: NativePlanPaymentRole

    public init(
        id: EntityID<PlanActualLink> = .init(), event: EntityID<LedgerEvent>, component: EntityID<EventComponent>,
        amount: Money, stage: EntityID<PaymentStage>? = nil, role: NativePlanPaymentRole = .payment
    ) {
        self.id = id
        self.event = event
        self.component = component
        self.amount = amount
        self.stage = stage
        self.role = role
    }
}

extension NativePlan {
    func keepingPayments(of kept: Set<EntityID<LedgerEvent>>) -> Self {
        var copy = self
        copy.payments.removeAll { !kept.contains($0.event) }
        return copy
    }
}

extension LedgerBook {
    var keptEventIDs: Set<EntityID<LedgerEvent>> {
        Set(events.filter { $0.metadata.state.hasFinancialEffect }.map(\.id))
    }
}

extension NativePlan {
    public var usesStatedEstimate: Bool { costs.isEmpty && selectedOption == nil }

    public var statedCost: EntityID<CostComponent> { .init(id) }

    public var currency: Currency? {
        let selected = options.first { $0.id == selectedOption }?.costs ?? []
        return estimate?.currency ?? (costs + selected).lazy.compactMap(\.price).first?.currency
            ?? stages.first?.amount.currency
    }

    public var selectedCosts: [NativePlanCost] {
        costs + (options.first { $0.id == selectedOption }?.costs ?? [])
    }
}

extension NativePlanRules {
    static func validateStructure(_ plan: NativePlan) throws {
        try validateCostsAndStages(plan)
        for option in plan.options { try NativeRecordChecks.name(option.name) }
        guard (1...120).contains(plan.horizonMonths) else { throw DomainValidationError.outOfRange("plan horizon") }
        try NativeRecordChecks.unique(plan.costs.map(\.id) + plan.options.flatMap(\.costs).map(\.id))
        try NativeRecordChecks.unique(plan.stages.map(\.id))
        try NativeRecordChecks.unique(plan.options.map(\.id))
        try NativeRecordChecks.unique(plan.payments.map(\.id))
        if let selected = plan.selectedOption, !plan.options.contains(where: { $0.id == selected }) {
            throw DomainValidationError.missingReference("selected plan option")
        }
        let stages = Set(plan.stages.map(\.id))
        try NativeRecordChecks.unique(plan.scenarios.map(\.id))
        for entry in plan.history { try NativeRecordChecks.text(entry.reason, maximumLength: 200) }
        try validateQuote(plan)
        for scenario in plan.scenarios { try validateScenario(scenario, plan: plan, stages: stages) }
        for payment in plan.payments {
            try payment.amount.requirePositive()
            guard let id = payment.stage else { continue }
            guard let stage = plan.stages.first(where: { $0.id == id }) else {
                throw DomainValidationError.missingReference("plan payment stage")
            }
            try payment.amount.require(currency: stage.amount.currency)
        }
    }

    private static func validateQuote(_ plan: NativePlan) throws {
        let quote = plan.quote
        try NativeRecordChecks.text(quote.source, maximumLength: 200)
        for revision in plan.revisions { try NativeRecordChecks.text(revision.reason, maximumLength: 200) }
        let range = [quote.low, plan.estimate, quote.high].compactMap { $0 }
        for value in range {
            try NativeRecordChecks.notNegative(value)
            try value.requireEntryPrecision()
        }
        guard Set(range.map(\.currency)).count <= 1,
            zip(range, range.dropFirst()).allSatisfy({ $0.amount <= $1.amount })
        else { throw DomainValidationError.invalidValue("plan estimate range") }
        if let observed = quote.observed, let until = quote.validUntil, until < observed {
            throw DomainValidationError.invalidValue("plan quote dates")
        }
    }

    private static func validateCostsAndStages(_ plan: NativePlan) throws {
        for cost in plan.costs + plan.options.flatMap(\.costs) {
            try NativeRecordChecks.name(cost.name)
            guard (1...99).contains(cost.quantity) else { throw DomainValidationError.outOfRange("plan cost quantity") }
            if let price = cost.price {
                try NativeRecordChecks.notNegative(price)
                try price.requireEntryPrecision()
            }
        }
        guard Set(plan.stages.map(\.amount.currency)).count <= 1 else { throw DomainValidationError.currencyMismatch }
        for stage in plan.stages {
            try NativeRecordChecks.name(stage.name)
            try stage.amount.requirePositive()
            try stage.amount.requireEntryPrecision()
            try NativeRecordChecks.text(stage.bookingNote, maximumLength: 200)
        }
    }

    private static func validateScenario(
        _ scenario: NativePlanScenario, plan: NativePlan, stages: Set<EntityID<PaymentStage>>
    ) throws {
        try NativeRecordChecks.name(scenario.name)
        guard (1...24).contains(scenario.horizonMonths) else {
            throw DomainValidationError.outOfRange("plan scenario horizon")
        }
        if let option = scenario.option, !plan.options.contains(where: { $0.id == option }) {
            throw DomainValidationError.missingReference("scenario plan option")
        }
        guard scenario.stageDates.keys.allSatisfy(stages.contains) else {
            throw DomainValidationError.missingReference("scenario plan stage")
        }
        for receipt in scenario.receipts {
            try NativeRecordChecks.name(receipt.name)
            try receipt.amount.requirePositive()
            try receipt.amount.requireEntryPrecision()
        }
    }
}

public struct NativePlanLifecycleEntry: Hashable, Sendable {
    public let status: NativePlanStatus
    public let reason: String?
    public let changedAt: Date

    public init(status: NativePlanStatus, reason: String? = nil, at changedAt: Date) {
        self.status = status
        self.reason = reason
        self.changedAt = changedAt
    }
}

public struct NativePlanScenarioReceipt: Hashable, Sendable, Identifiable {
    public let id: EntityID<ForecastAssumption>
    public var name: String
    public var amount: Money
    public var date: FinancialDate?

    public init(
        id: EntityID<ForecastAssumption> = .init(), name: String, amount: Money, date: FinancialDate?
    ) {
        self.id = id
        self.name = name
        self.amount = amount
        self.date = date
    }
}

public struct NativePlanScenario: Hashable, Sendable, Identifiable {
    public let id: EntityID<Scenario>
    public var name: String
    public var horizonMonths: Int
    public var floor: Money
    public var stageDates: [EntityID<PaymentStage>: FinancialDate]
    public var option: EntityID<PlanVariant>?
    public var receipts: [NativePlanScenarioReceipt]

    public init(
        id: EntityID<Scenario> = .init(), name: String, horizonMonths: Int = 12, floor: Money,
        stageDates: [EntityID<PaymentStage>: FinancialDate] = [:], option: EntityID<PlanVariant>? = nil,
        receipts: [NativePlanScenarioReceipt] = []
    ) {
        self.id = id
        self.name = name
        self.horizonMonths = horizonMonths
        self.floor = floor
        self.stageDates = stageDates
        self.option = option
        self.receipts = receipts
    }
}
