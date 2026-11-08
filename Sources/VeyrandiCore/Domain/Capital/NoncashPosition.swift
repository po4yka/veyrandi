public import Foundation

public enum NoncashDirection: String, Hashable, Sendable, CaseIterable { case asset, liability }

public struct NoncashValuation: Hashable, Sendable, Identifiable {
    public let id: UUID
    public let date: FinancialDate
    public let value: Money
    public let source: String
    public let recordedAt: Date

    public init(id: UUID = UUID(), date: FinancialDate, value: Money, source: String, recordedAt: Date) throws {
        try PlanningValidation.nonnegative(value)
        try PlanningValidation.name(source)
        guard recordedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.outOfRange("valuation time")
        }
        self.id = id; self.date = date; self.value = value; self.source = source; self.recordedAt = recordedAt
    }
}

public struct NoncashDefinition: Hashable, Sendable {
    public static let defaultFreshnessDays = 365
    public static let freshnessRange = 0...36_500
    public let name: String
    public let direction: NoncashDirection
    public let ownership: ExactDecimal
    /// A valuation older than this many days stays in the total and is marked stale.
    public let freshnessDays: Int
    public let includedInNetWorth: Bool
    /// The row identity of the capital position that already states this economic value, so it counts once.
    public let economicIdentity: String?
    public let note: String?

    public init(
        name: String, direction: NoncashDirection, ownership: ExactDecimal = .one,
        freshnessDays: Int = defaultFreshnessDays,
        includedInNetWorth: Bool = true, economicIdentity: String? = nil, note: String? = nil
    ) throws {
        try PlanningValidation.name(name)
        try PlanningValidation.fraction(ownership)
        guard ownership.isPositive, Self.freshnessRange.contains(freshnessDays) else {
            throw DomainValidationError.outOfRange("noncash position")
        }
        if let economicIdentity { try PlanningValidation.name(economicIdentity) }
        self.name = name; self.direction = direction; self.ownership = ownership
        self.freshnessDays = freshnessDays; self.includedInNetWorth = includedInNetWorth
        self.economicIdentity = economicIdentity; self.note = note
    }
}

/// An owned asset or an owed amount that has no account, stated by dated manual valuations. Every valuation stays,
/// so a new value never replaces an earlier one, and no valuation moves cash.
public struct NoncashPosition: DomainEntity, Hashable, Sendable {
    public static let stableTag = "NoncashPosition"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let definition: NoncashDefinition
    public let valuations: [NoncashValuation]
    /// From this date net worth no longer counts the position. Only an archived position has one.
    public let archivedOn: FinancialDate?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, definition: NoncashDefinition,
        valuations: [NoncashValuation], archivedOn: FinancialDate? = nil
    ) throws {
        guard !valuations.isEmpty, valuations.count <= 4096, Set(valuations.map(\.id)).count == valuations.count else {
            throw DomainValidationError.invalidValue("noncash valuations")
        }
        guard metadata.state != .archived || archivedOn != nil else {
            throw DomainValidationError.invalidState("noncash archive")
        }
        if let archivedOn {
            guard !metadata.state.isActive, let first = valuations.map(\.date).min(), archivedOn >= first else {
                throw DomainValidationError.invalidValue("noncash archive date")
            }
        }
        self.id = id; self.metadata = metadata; self.definition = definition; self.valuations = valuations
        self.archivedOn = archivedOn
    }

    public var firstDate: FinancialDate? { valuations.map(\.date).min() }

    /// The latest valuation on or before the day. A later record of one date replaces an earlier one of that date.
    public func valuation(asOf day: FinancialDate) -> NoncashValuation? {
        valuations.filter { $0.date <= day }.max {
            $0.date == $1.date ? $0.recordedAt < $1.recordedAt : $0.date < $1.date
        }
    }

    /// The value times the owned share, in the currency of the valuation, on or before the day. Nothing from the
    /// archive date on.
    public func ownedValue(asOf day: FinancialDate) throws -> ExactQuantity? {
        if let archivedOn, archivedOn <= day { return nil }
        return try valuation(asOf: day).map {
            try MoneyCalculations.quantity($0.value).scaled(by: ExactRational(definition.ownership))
        }
    }

    /// True when a later record of the same date replaces the valuation.
    public func replaced(_ valuation: NoncashValuation) -> Bool {
        valuations.contains { $0.date == valuation.date && $0.recordedAt > valuation.recordedAt }
    }

    public func isStale(asOf day: FinancialDate) throws -> Bool {
        guard let valuation = valuation(asOf: day), archivedOn.map({ $0 > day }) ?? true else { return false }
        return valuation.date.days(to: day) > definition.freshnessDays
    }
}

extension LedgerCommandWorkingRead {
    /// A valuation is retained history: a command may add valuations but it may not change or remove one.
    mutating func updateNoncash(_ value: NoncashPosition, at instant: Date) throws {
        let old = noncash.first { $0.id == value.id }
        if let old {
            guard old.valuations.allSatisfy({ value.valuations.contains($0) }), old.metadata.state.isActive else {
                throw DomainValidationError.invalidState("noncash valuation history")
            }
        }
        noncash.upsert(
            try .init(
                id: value.id, metadata: rebasedMetadata(value.metadata, previous: old?.metadata, at: instant),
                definition: value.definition, valuations: value.valuations, archivedOn: value.archivedOn),
            id: \.id)
    }
}
