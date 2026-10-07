public struct CalculationFieldKey: Hashable, Sendable {
    public let reference: EntityPointer
    public let name: String

    public init(reference: EntityPointer, name: String) throws {
        try PlanningValidation.name(name)
        self.reference = reference
        self.name = name
    }
}

public enum CalculationGap: Hashable, Sendable {
    case missingRecord(EntityPointer)
    case missingField(CalculationFieldKey, reason: String)
    case missingDate(EntityPointer, CalculationDateBasis)
    case outsideDates(EntityPointer)
    case missingDependency(owner: EntityPointer, dependency: EntityPointer)

    public var reference: EntityPointer {
        switch self {
        case .missingRecord(let reference), .missingDate(let reference, _), .outsideDates(let reference):
            return reference
        case .missingField(let key, _): return key.reference
        case .missingDependency(let owner, _): return owner
        }
    }
}

public struct ResolvedCalculationInput: Hashable, Sendable {
    public let record: CalculationInputRevision
    public let metadata: RecordMetadata
    public let readBasis: CalculationReadBasis
    public let dates: DateRoles?
    public let dependencies: Set<EntityPointer>
    public let provenance: [CalculationProvenance]
    public let disclosure: CalculationDisclosure

    public init(
        record: CalculationInputRevision, metadata: RecordMetadata, readBasis: CalculationReadBasis,
        details: CalculationInputDetails
    ) throws {
        try record.reference.require(spaceID: metadata.spaceID)
        try metadata.require(spaceID: readBasis.spaceID)
        guard record.revision == metadata.revision else { throw DomainValidationError.conflict }
        guard metadata.state.hasFinancialEffect else { throw DomainValidationError.invalidState("trashed input") }
        for dependency in details.dependencies { try dependency.require(spaceID: metadata.spaceID) }
        for value in record.values {
            try value.datum?.requireScope(readBasis.spaceID)
            try PlanningValidation.name(value.fieldName)
            if case .missing(_, let reason) = value { try PlanningValidation.name(reason) }
        }
        try PlanningValidation.unique(record.values.map(\.fieldName))
        self.record = record
        self.metadata = metadata
        self.readBasis = readBasis
        dates = details.dates
        dependencies = details.dependencies
        provenance = details.provenance
        disclosure = details.disclosure
    }
}

public struct CalculationInputDetails: Hashable, Sendable {
    public let dates: DateRoles?
    public let dependencies: Set<EntityPointer>
    public let provenance: [CalculationProvenance]
    public let disclosure: CalculationDisclosure

    public init(
        dates: DateRoles? = nil, dependencies: Set<EntityPointer> = [],
        provenance: [CalculationProvenance] = [], disclosure: CalculationDisclosure
    ) {
        self.dates = dates
        self.dependencies = dependencies
        self.provenance = provenance
        self.disclosure = disclosure
    }
}

extension CalculationInputValue {
    public var fieldName: String {
        switch self {
        case .exact(let name, _), .ratio(let name, _), .missing(let name, _), .money(let name, _),
            .quantity(let name, _), .rate(let name, _), .price(let name, _),
            .date(let name, _), .label(let name, _):
            return name
        }
    }
}
