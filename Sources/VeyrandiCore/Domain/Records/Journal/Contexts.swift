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
        try DomainValidation.name(name)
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
        try DomainValidation.name(name)
        self.id = id
        self.metadata = metadata
        self.name = name
        self.location = location
        self.address = address
    }
}
