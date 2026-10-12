public import Foundation

public enum CostKind: String, Hashable, Sendable { case item, tax, fee, delivery, contingency, deposit, runningCost }

public struct CostPricing: Hashable, Sendable {
    public let quantity: ExactDecimal?
    public let unitPrice: Money?
    public let estimate: EstimateRange
    public let includedInParent: Bool

    public init(
        quantity: ExactDecimal? = nil, unitPrice: Money? = nil, estimate: EstimateRange, includedInParent: Bool = false
    ) throws {
        if let quantity, quantity.isNegative { throw DomainValidationError.outOfRange("cost quantity") }
        if let unitPrice { try PlanningValidation.nonnegative(unitPrice) }
        // The engine prices a component from quantity times unit price, or from the estimate range, never both.
        if quantity != nil, unitPrice == nil {
            throw DomainValidationError.invalidValue("cost quantity without unit price")
        }
        if unitPrice != nil, estimate.low != nil || estimate.target != nil || estimate.high != nil {
            throw DomainValidationError.invalidValue("cost unit price with estimate")
        }
        self.quantity = quantity
        self.unitPrice = unitPrice
        self.estimate = estimate
        self.includedInParent = includedInParent
    }
}

public struct CostDefinition: Hashable, Sendable {
    public let name: String
    public let kind: CostKind
    public let required: Bool
    public let parent: ScopedReference<CostComponent>?
    public let pricing: CostPricing

    public init(
        name: String, kind: CostKind, required: Bool = true, parent: ScopedReference<CostComponent>? = nil,
        pricing: CostPricing
    ) throws {
        try PlanningValidation.name(name)
        self.name = name
        self.kind = kind
        self.required = required
        self.parent = parent
        self.pricing = pricing
    }
}

public struct CostComponent: DomainEntity, Hashable, Sendable {
    public static let stableTag = "CostComponent"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let variant: ScopedReference<PlanVariant>
    public let definition: CostDefinition

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, variant: ScopedReference<PlanVariant>,
        definition: CostDefinition
    ) throws {
        try variant.require(spaceID: metadata.spaceID)
        try definition.parent?.require(spaceID: metadata.spaceID)
        guard definition.parent?.id != id else { throw DomainValidationError.invalidValue("self-parent cost") }
        self.id = id
        self.metadata = metadata
        self.variant = variant
        self.definition = definition
    }

    /// Checks every chain once: a component whose ancestors were verified by an earlier chain stops the walk, and the
    /// current path detects a cycle. Space and variant are compared per edge, which is transitive along a chain.
    public static func validateHierarchy(_ components: [Self]) throws {
        try PlanningValidation.unique(components.map(\.id))
        let byID = Dictionary(uniqueKeysWithValues: components.map { ($0.id, $0) })
        var verified: Set<EntityID<Self>> = []
        for root in components where root.metadata.state.hasFinancialEffect {
            var path: Set<EntityID<Self>> = []
            var current = root
            while !verified.contains(current.id) {
                guard path.insert(current.id).inserted else { throw DomainValidationError.invalidValue("cost cycle") }
                guard let reference = current.definition.parent else { break }
                try reference.require(spaceID: current.metadata.spaceID)
                guard let next = byID[reference.id] else {
                    throw DomainValidationError.missingReference("parent cost")
                }
                try next.metadata.require(spaceID: current.metadata.spaceID)
                guard next.variant == current.variant else {
                    throw DomainValidationError.invalidValue("parent cost variant")
                }
                current = next
            }
            verified.formUnion(path)
        }
    }
}

public struct EstimateBasis: Hashable, Sendable {
    public let observedAt: Date
    public let expiresAt: Date?
    public let source: String

    public init(observedAt: Date, expiresAt: Date? = nil, source: String) throws {
        try PlanningValidation.name(source)
        guard observedAt.timeIntervalSinceReferenceDate.isFinite,
            expiresAt.map({ $0.timeIntervalSinceReferenceDate.isFinite && $0 >= observedAt }) ?? true
        else {
            throw DomainValidationError.outOfRange("estimate expiry")
        }
        self.observedAt = observedAt
        self.expiresAt = expiresAt
        self.source = source
    }
}

public struct EstimateRevision: DomainEntity, Hashable, Sendable {
    public static let stableTag = "EstimateRevision"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let component: ScopedReference<CostComponent>
    public let range: EstimateRange
    public let basis: EstimateBasis

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, component: ScopedReference<CostComponent>,
        range: EstimateRange, basis: EstimateBasis
    ) throws {
        try component.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.component = component
        self.range = range
        self.basis = basis
    }
}
