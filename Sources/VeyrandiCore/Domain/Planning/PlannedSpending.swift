public enum PlanKind: String, Hashable, Sendable { case purchase, relocation, repair, other }
public enum PlanStatus: String, Hashable, Sendable { case intended, active, fulfilled, completed, cancelled, archived }

public struct PlanDefinition: Hashable, Sendable {
    public let name: String
    public let kind: PlanKind
    public let status: PlanStatus
    public let parent: ScopedReference<PlannedSpending>?
    public let fundingTarget: ScopedReference<FundingTarget>?

    public init(
        name: String, kind: PlanKind, status: PlanStatus = .intended,
        parent: ScopedReference<PlannedSpending>? = nil, fundingTarget: ScopedReference<FundingTarget>? = nil
    ) throws {
        try DomainValidation.name(name)
        self.name = name
        self.kind = kind
        self.status = status
        self.parent = parent
        self.fundingTarget = fundingTarget
    }
}

public struct PlannedSpending: DomainEntity, Hashable, Sendable {
    public static let stableTag = "PlannedSpending"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let definition: PlanDefinition

    public init(id: EntityID<Self> = EntityID(), metadata: RecordMetadata, definition: PlanDefinition) throws {
        try definition.parent?.require(spaceID: metadata.spaceID)
        try definition.fundingTarget?.require(spaceID: metadata.spaceID)
        guard definition.parent?.id != id else { throw DomainValidationError.invalidValue("self-parent plan") }
        self.id = id
        self.metadata = metadata
        self.definition = definition
    }

    public static func validateHierarchy(_ plans: [Self]) throws {
        try DomainValidation.unique(plans.map(\.id))
        let byID = Dictionary(uniqueKeysWithValues: plans.map { ($0.id, $0) })
        for plan in plans {
            var seen: Set<EntityID<Self>> = [plan.id]
            var parent = plan.definition.parent
            while let reference = parent {
                try reference.require(spaceID: plan.metadata.spaceID)
                guard seen.insert(reference.id).inserted else { throw DomainValidationError.invalidValue("plan cycle") }
                guard let next = byID[reference.id] else { throw DomainValidationError.missingReference("parent plan") }
                try next.metadata.require(spaceID: plan.metadata.spaceID)
                parent = next.definition.parent
            }
        }
    }
}

public struct EstimateRange: Hashable, Sendable {
    public let low: Money?
    public let target: Money?
    public let high: Money?

    public var isRange: Bool { low != high }

    public init(low: Money? = nil, target: Money? = nil, high: Money? = nil) throws {
        let values = [low, target, high].compactMap { $0 }
        for money in values { try DomainValidation.nonnegative(money) }
        if let first = values.first {
            guard values.allSatisfy({ $0.currency == first.currency }) else {
                throw DomainValidationError.currencyMismatch
            }
        }
        for pair in zip(values, values.dropFirst()) {
            guard pair.0.amount <= pair.1.amount else { throw DomainValidationError.outOfRange("estimate order") }
        }
        self.low = low
        self.target = target
        self.high = high
    }
}

public struct PlanVariant: DomainEntity, Hashable, Sendable {
    public static let stableTag = "PlanVariant"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let plan: ScopedReference<PlannedSpending>
    public let name: String
    public let exclusiveGroup: EntityID<PlanVariantGroup>?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, plan: ScopedReference<PlannedSpending>,
        name: String, exclusiveGroup: EntityID<PlanVariantGroup>? = nil
    ) throws {
        try plan.require(spaceID: metadata.spaceID)
        try DomainValidation.name(name)
        self.id = id
        self.metadata = metadata
        self.plan = plan
        self.name = name
        self.exclusiveGroup = exclusiveGroup
    }
}

public enum PlanVariantGroup: Sendable {}
