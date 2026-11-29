public import Foundation
public import VeyrandiCore

public enum NativePlanConfidence: String, Hashable, Sendable, CaseIterable { case low, medium, high }
public enum NativePlanPriority: String, Hashable, Sendable, CaseIterable { case low, normal, high }

public struct NativePlanQuote: Hashable, Sendable {
    public var source: String?
    public var observed: FinancialDate?
    public var validUntil: FinancialDate?
    public var low: Money?
    public var high: Money?
    public var confidence: NativePlanConfidence?

    public init(
        source: String? = nil, observed: FinancialDate? = nil, validUntil: FinancialDate? = nil, low: Money? = nil,
        high: Money? = nil, confidence: NativePlanConfidence? = nil
    ) {
        self.source = source
        self.observed = observed
        self.validUntil = validUntil
        self.low = low
        self.high = high
        self.confidence = confidence
    }

    public func expired(on day: FinancialDate) -> Bool { validUntil.map { $0 < day } ?? false }
}

public struct NativePlanEstimateRevision: Hashable, Sendable {
    public let previous: Money?
    public let revised: Money?
    public let reason: String?
    public let changedAt: Date

    public init(previous: Money?, revised: Money?, reason: String?, at changedAt: Date) {
        self.previous = previous
        self.revised = revised
        self.reason = reason
        self.changedAt = changedAt
    }

    public var change: Money? {
        guard let previous, let revised, previous.currency == revised.currency else { return nil }
        do {
            return try revised.subtracting(previous)
        } catch {
            NativeFailureLog.record("plan estimate change", error)
            return nil
        }
    }
}

public enum NativePlanEstimates {
    public static func revise(
        _ plan: NativePlan, estimate: Money?, quote: NativePlanQuote, reason: String?, at instant: Date
    ) throws -> NativePlan {
        let reason = reason.flatMap { DomainText.label($0, maximumLength: 200) }
        guard estimate != plan.estimate || quote != plan.quote else { throw DomainValidationError.conflict }
        var revised = plan
        revised.estimate = estimate
        revised.quote = quote
        if estimate != plan.estimate {
            revised.revisions.append(.init(previous: plan.estimate, revised: estimate, reason: reason, at: instant))
        }
        revised.updatedAt = max(instant, plan.createdAt)
        try NativeLifeRules.validate(revised)
        return revised
    }
}

public struct NativePlanPurchase: Hashable, Sendable {
    public var quantity: Int
    public var price: Money?
    public var fees: Money?
    public var feesIncluded: Bool

    public init(quantity: Int = 1, price: Money? = nil, fees: Money? = nil, feesIncluded: Bool = false) {
        self.quantity = quantity
        self.price = price
        self.fees = fees
        self.feesIncluded = feesIncluded
    }

    public init?(reading plan: NativePlan) {
        let items = plan.costs.filter { $0.kind == .item }
        let fees = plan.costs.filter { $0.kind == .delivery }
        guard plan.options.isEmpty, items.count == 1, fees.count <= 1, items.count + fees.count == plan.costs.count,
            let item = items.first, item.frequency == .once
        else { return nil }
        self.init(
            quantity: item.quantity, price: item.price, fees: fees.first?.price,
            feesIncluded: fees.first?.includedInPrice ?? false)
    }

    public func total() throws -> Money? {
        guard let price, (1...99).contains(quantity) else { return nil }
        let items = try price.multiplied(by: ExactDecimal(integer: Int64(quantity)))
        guard let fees, !feesIncluded else { return items }
        return try items.adding(fees)
    }

    public func costs(
        name: String, feeName: String = "Delivery or fees", keeping existing: [NativePlanCost] = []
    ) throws -> [NativePlanCost] {
        guard (1...99).contains(quantity) else { throw DomainValidationError.invalidValue("plan quantity") }
        var item = existing.first { $0.kind == .item } ?? NativePlanCost(name: name, kind: .item, price: nil)
        item.quantity = quantity
        item.price = price
        var costs = [item]
        if let fees {
            var fee =
                existing.first { $0.kind == .delivery } ?? NativePlanCost(name: feeName, kind: .delivery, price: nil)
            fee.price = fees
            fee.includedInPrice = feesIncluded
            costs.append(fee)
        }
        return costs
    }
}

public struct NativePlanTemplate: Hashable, Sendable, Identifiable {
    public let id: UUID
    public var name: String
    public var kind: PlanKind
    public var category: EntityID<VeyrandiCore.Category>?
    public var estimate: Money?
    public var costs: [NativePlanCost]
    public var priority: NativePlanPriority
    public var note: String?

    public init(
        id: UUID = UUID(), name: String, kind: PlanKind, category: EntityID<VeyrandiCore.Category>? = nil,
        estimate: Money? = nil, costs: [NativePlanCost] = [], priority: NativePlanPriority = .normal,
        note: String? = nil
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.category = category
        self.estimate = estimate
        self.costs = costs
        self.priority = priority
        self.note = note
    }
}

public enum NativePlanTemplates {
    public enum Failure: Error, Hashable, Sendable { case nameTaken }

    public static func duplicate(_ plan: NativePlan, name: String, at instant: Date) throws -> NativePlan {
        var stages: [EntityID<PaymentStage>: EntityID<PaymentStage>] = [:]
        for stage in plan.stages { stages[stage.id] = .init() }
        var options: [EntityID<PlanVariant>: EntityID<PlanVariant>] = [:]
        for option in plan.options { options[option.id] = .init() }
        let status: NativePlanStatus = plan.status == .draft ? .draft : .active
        let copy = NativePlan(
            name: name, kind: plan.kind, status: status, targetDate: plan.targetDate, estimate: plan.estimate,
            category: plan.category, note: plan.note, wishlist: plan.kind == .purchase ? .wanted : nil,
            costs: plan.costs.map(renewed),
            stages: plan.stages.map { stage in
                var copy = stage
                copy.id = stages[stage.id] ?? .init()
                return copy
            },
            options: plan.options.map { option in
                var copy = option
                copy.id = options[option.id] ?? .init()
                copy.costs = option.costs.map(renewed)
                return copy
            },
            selectedOption: plan.selectedOption.flatMap { options[$0] }, horizonMonths: plan.horizonMonths,
            history: [.init(status: status, reason: "Copied from \(plan.name)", at: instant)],
            quote: plan.quote, priority: plan.priority, createdAt: instant, updatedAt: instant)
        try NativeLifeRules.validate(copy)
        return copy
    }

    public static func save(_ plan: NativePlan, name: String, in book: inout NativeLifeBook) throws {
        guard let name = DomainText.label(name, maximumLength: 80) else {
            throw DomainValidationError.invalidValue("template name")
        }
        guard !book.planTemplates.contains(where: { $0.name.lowercased() == name.lowercased() }) else {
            throw Failure.nameTaken
        }
        book.planTemplates.append(
            .init(
                name: name, kind: plan.kind, category: plan.category, estimate: plan.estimate,
                costs: plan.costs.map(renewed), priority: plan.priority, note: plan.note))
        try book.validate()
    }

    public static func plan(from template: NativePlanTemplate, at instant: Date) throws -> NativePlan {
        let plan = NativePlan(
            name: template.name, kind: template.kind, status: .active, estimate: template.estimate,
            category: template.category, note: template.note,
            wishlist: template.kind == .purchase ? .wanted : nil, costs: template.costs.map(renewed),
            priority: template.priority, createdAt: instant, updatedAt: instant)
        try NativeLifeRules.validate(plan)
        return plan
    }

    private static func renewed(_ cost: NativePlanCost) -> NativePlanCost {
        var copy = cost
        copy.id = .init()
        return copy
    }
}
