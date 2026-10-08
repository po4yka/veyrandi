public enum ContextKind: String, Hashable, Sendable { case trip, relocation, renovation, event, other }

public struct ContextDefinition: Hashable, Sendable {
    public let name: String
    public let kind: ContextKind
    public let dates: FinancialDateRange?
    public let cover: ScopedReference<Attachment>?
    public let note: String?

    public init(
        name: String, kind: ContextKind, dates: FinancialDateRange? = nil, cover: ScopedReference<Attachment>? = nil,
        note: String? = nil
    ) throws {
        try PlanningValidation.name(name)
        self.name = name
        self.kind = kind
        self.dates = dates
        self.cover = cover
        self.note = note
    }
}

public struct Context: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Context"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let definition: ContextDefinition

    public init(id: EntityID<Self> = EntityID(), metadata: RecordMetadata, definition: ContextDefinition) throws {
        try definition.cover?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.definition = definition
    }
}

public enum ContextTarget: Hashable, Sendable {
    case event(ScopedReference<LedgerEvent>)
    case plan(ScopedReference<PlannedSpending>)
    case obligation(ScopedReference<Obligation>)
    case place(ScopedReference<Place>)

    func require(spaceID: SpaceID) throws {
        switch self {
        case .event(let reference): try reference.require(spaceID: spaceID)
        case .plan(let reference): try reference.require(spaceID: spaceID)
        case .obligation(let reference): try reference.require(spaceID: spaceID)
        case .place(let reference): try reference.require(spaceID: spaceID)
        }
    }
}

public enum ContextAttribution: Hashable, Sendable { case fullReference, apportioned(Money) }

public struct ContextLink: DomainEntity, Hashable, Sendable {
    public static let stableTag = "ContextLink"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let context: ScopedReference<Context>
    public let target: ContextTarget
    public let attribution: ContextAttribution

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, context: ScopedReference<Context>,
        target: ContextTarget, attribution: ContextAttribution = .fullReference
    ) throws {
        try context.require(spaceID: metadata.spaceID)
        try target.require(spaceID: metadata.spaceID)
        if case .apportioned(let amount) = attribution { try PlanningValidation.nonnegative(amount) }
        self.id = id
        self.metadata = metadata
        self.context = context
        self.target = target
        self.attribution = attribution
    }

    /// Requires apportioned shares of one target, one effective share per context, and a total equal to `available`.
    public static func validateFullyApportioned(_ links: [Self], available: Money) throws {
        try PlanningValidation.unique(links.map(\.id))
        let target = links.first?.target
        var amounts: [Money] = []
        var contexts: [ScopedReference<Context>] = []
        for link in links {
            guard link.target == target, case .apportioned(let amount) = link.attribution else {
                throw DomainValidationError.invalidValue("apportioned context basis")
            }
            if link.metadata.state.hasFinancialEffect {
                amounts.append(amount)
                contexts.append(link.context)
            }
        }
        try PlanningValidation.unique(contexts)
        let total = try PlanningValidation.total(amounts, currency: available.currency)
        guard total == available else { throw DomainValidationError.invalidValue("context shares total") }
    }
}

public struct GeoLocation: Hashable, Sendable {
    public let latitude: Double
    public let longitude: Double
    public let accuracyMeters: Double?

    public init(latitude: Double, longitude: Double, accuracyMeters: Double? = nil) throws {
        guard latitude.isFinite, longitude.isFinite, (-90...90).contains(latitude), (-180...180).contains(longitude),
            accuracyMeters.map({ $0.isFinite && $0 >= 0 }) ?? true
        else {
            throw DomainValidationError.outOfRange("location")
        }
        self.latitude = latitude
        self.longitude = longitude
        self.accuracyMeters = accuracyMeters
    }
}

public struct Place: DomainEntity, Hashable, Sendable {
    public static let stableTag = "Place"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let name: String
    public let location: GeoLocation?
    public let address: String?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, name: String, location: GeoLocation? = nil,
        address: String? = nil
    ) throws {
        try PlanningValidation.name(name)
        self.id = id
        self.metadata = metadata
        self.name = name
        self.location = location
        self.address = address
    }
}
