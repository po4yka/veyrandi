public import Foundation

public enum ComparisonMetric: Hashable, Sendable {
    case income, consumption, netWealth, workTime, savingTime
}

public enum PopulationBasis: Hashable, Sendable {
    case person, adult, household, equivalizedHousehold
}

public struct ComparisonDefinition: Hashable, Sendable {
    public let metric: ComparisonMetric
    public let geography: String
    public let population: PopulationBasis
    public let referenceYear: Int
    public let reportingCurrency: Currency

    public init(
        metric: ComparisonMetric, geography: String, population: PopulationBasis,
        referenceYear: Int, reportingCurrency: Currency
    ) throws {
        guard !geography.isEmpty, (1...9999).contains(referenceYear) else {
            throw DomainValidationError.invalidValue("comparison definition")
        }
        self.metric = metric
        self.geography = geography
        self.population = population
        self.referenceYear = referenceYear
        self.reportingCurrency = reportingCurrency
    }
}

public struct ComparisonProfile: Hashable, DomainEntity {
    public static let stableTag = "ComparisonProfile"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let owner: EntityID<LocalIdentity>
    public let definition: ComparisonDefinition

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        owner: EntityID<LocalIdentity>, definition: ComparisonDefinition
    ) {
        self.id = id
        self.metadata = metadata
        self.owner = owner
        self.definition = definition
    }
}

public struct StatisticalProvenance: Hashable, Sendable {
    public let publisher: String
    public let seriesID: String
    public let releaseRevision: String
    public let publishedAt: Date?
    public let observedAt: Date

    public init(
        publisher: String, seriesID: String, releaseRevision: String, publishedAt: Date?, observedAt: Date
    ) throws {
        if let publishedAt {
            try IntegrationValidation.requireFinite(publishedAt, field: "statistical publication instant")
        }
        try IntegrationValidation.requireFinite(observedAt, field: "statistical observation instant")
        guard !publisher.isEmpty, !seriesID.isEmpty, !releaseRevision.isEmpty,
            publishedAt.map({ observedAt >= $0 }) ?? true
        else {
            throw DomainValidationError.invalidValue("statistical provenance")
        }
        self.publisher = publisher
        self.seriesID = seriesID
        self.releaseRevision = releaseRevision
        self.publishedAt = publishedAt
        self.observedAt = observedAt
    }
}

public enum FormulaValue: Hashable, Sendable {
    case money(Money), quantity(ExactDecimal, unit: String), date(FinancialDate)
    case exact(ExactQuantity), interval(QuantityInterval)
    case unknown(reason: String)
}

public struct FormulaInput: Hashable, Sendable {
    public let name: String
    public let value: FormulaValue
    public let references: Set<EntityPointer>

    public init(name: String, value: FormulaValue, references: Set<EntityPointer> = []) throws {
        guard !name.isEmpty else { throw DomainValidationError.invalidValue("formula input") }
        self.name = name
        self.value = value
        self.references = references
    }

    public func require(spaceID: SpaceID) throws {
        try value.require(spaceID: spaceID)
        for reference in references { try reference.require(spaceID: spaceID) }
    }
}

public struct StatisticalObservation: Hashable, DomainEntity {
    public static let stableTag = "StatisticalObservation"
    public let id: EntityID<Self>
    public let definition: ComparisonDefinition
    public let value: FormulaValue
    public let provenance: StatisticalProvenance

    public init(
        id: EntityID<Self> = .init(), definition: ComparisonDefinition, value: FormulaValue,
        provenance: StatisticalProvenance
    ) throws {
        try StatisticalValueRules.require(value: value, definition: definition)
        self.id = id
        self.definition = definition
        self.value = value
        self.provenance = provenance
    }
}

public enum FactPrecision: Hashable, Sendable {
    case point, band, unavailable
}

public struct FactResult: Hashable, Sendable {
    public let value: FormulaValue
    public let precision: FactPrecision
    public let warnings: Set<String>

    public init(value: FormulaValue, precision: FactPrecision, warnings: Set<String> = []) throws {
        if case .unknown = value {
            guard precision == .unavailable else { throw DomainValidationError.invalidValue("unknown fact precision") }
        } else if precision == .unavailable {
            throw DomainValidationError.invalidValue("known unavailable fact")
        }
        if case .interval = value {
            guard precision == .band else { throw DomainValidationError.invalidValue("interval fact precision") }
        } else if precision == .band {
            throw DomainValidationError.invalidValue("band fact needs interval")
        }
        self.value = value
        self.precision = precision
        self.warnings = warnings
    }
}

public struct SavedFact: Hashable, DomainEntity {
    public static let stableTag = "SavedFact"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let profile: ScopedReference<ComparisonProfile>
    public let snapshot: ScopedReference<CalculationSnapshot>
    public let snapshotRevision: Revision
    public let result: FactResult

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, profile: ScopedReference<ComparisonProfile>,
        snapshot: ScopedReference<CalculationSnapshot>, snapshotRevision: Revision, result: FactResult
    ) throws {
        try profile.require(spaceID: metadata.spaceID)
        try snapshot.require(spaceID: metadata.spaceID)
        try result.value.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.profile = profile
        self.snapshot = snapshot
        self.snapshotRevision = snapshotRevision
        self.result = result
    }

    /// Checks the fact against the current local profile and snapshot records: same identifiers and space, the
    /// pinned snapshot revision, and a result that agrees with the profile definition. An unavailable result holds
    /// no value and passes the unit check.
    public func validate(profile: ComparisonProfile, snapshot: CalculationSnapshot) throws {
        guard profile.id == self.profile.id else { throw DomainValidationError.missingReference("saved fact profile") }
        guard snapshot.id == self.snapshot.id else {
            throw DomainValidationError.missingReference("saved fact snapshot")
        }
        try profile.metadata.require(spaceID: metadata.spaceID)
        try snapshot.metadata.require(spaceID: metadata.spaceID)
        guard snapshot.metadata.revision == snapshotRevision else { throw DomainValidationError.conflict }
        if case .unknown = result.value { return }
        try StatisticalValueRules.require(value: result.value, definition: profile.definition)
    }
}

extension FormulaValue {
    public func require(spaceID: SpaceID) throws {
        let unit: NumericUnit?
        switch self {
        case .exact(let value): unit = value.unit
        case .interval(let value): unit = value.unit
        case .money, .quantity, .date, .unknown: unit = nil
        }
        if case .asset(let reference) = unit { try reference.require(spaceID: spaceID) }
    }
}

/// The unit rules that tie a statistical value to its comparison definition. Money metrics need money in the
/// reporting currency, and time metrics need a duration. A date, a free-form quantity and an unknown value carry no
/// comparable unit.
enum StatisticalValueRules {
    static func require(unit: NumericUnit, definition: ComparisonDefinition) throws {
        if case .money(let currency) = unit {
            guard currency == definition.reportingCurrency else { throw DomainValidationError.currencyMismatch }
        }
        switch definition.metric {
        case .income, .consumption, .netWealth:
            guard case .money = unit else { throw DomainValidationError.invalidValue("monetary statistical metric") }
        case .workTime, .savingTime:
            guard case .duration = unit else { throw DomainValidationError.invalidValue("time statistical metric") }
        }
    }

    static func require(value: FormulaValue, definition: ComparisonDefinition) throws {
        switch value {
        case .money(let money): try require(unit: .money(money.currency), definition: definition)
        case .exact(let quantity): try require(unit: quantity.unit, definition: definition)
        case .interval(let interval): try require(unit: interval.unit, definition: definition)
        case .quantity, .date, .unknown: throw DomainValidationError.invalidValue("statistical value")
        }
    }
}
