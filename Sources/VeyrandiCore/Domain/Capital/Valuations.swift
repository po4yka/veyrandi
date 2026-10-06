import Foundation

public enum PriceOrigin: Hashable, Sendable { case manual, provider(identifier: String, vintage: String) }

public struct PriceBasis: Hashable, Sendable {
    public let unitPrice: Money
    public let financialDate: FinancialDate
    public let observedAt: Date
    public let expiresAt: Date?
    public let origin: PriceOrigin

    public init(
        unitPrice: Money, financialDate: FinancialDate, observedAt: Date, expiresAt: Date? = nil, origin: PriceOrigin
    ) throws {
        try PlanningValidation.nonnegative(unitPrice)
        guard observedAt.timeIntervalSinceReferenceDate.isFinite,
            expiresAt.map({ $0.timeIntervalSinceReferenceDate.isFinite && $0 >= observedAt }) ?? true
        else {
            throw DomainValidationError.outOfRange("quote time")
        }
        if case .provider(let identifier, let vintage) = origin {
            try PlanningValidation.name(identifier)
            try PlanningValidation.name(vintage)
        }
        self.unitPrice = unitPrice
        self.financialDate = financialDate
        self.observedAt = observedAt
        self.expiresAt = expiresAt
        self.origin = origin
    }
}

public struct PriceObservation: DomainEntity, Hashable, Sendable {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let asset: ScopedReference<Asset>
    public let basis: PriceBasis

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, asset: ScopedReference<Asset>, basis: PriceBasis
    ) throws {
        try asset.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.asset = asset
        self.basis = basis
    }
}

public struct ValuationInput: DomainEntity, Hashable, Sendable {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let position: ScopedReference<AssetPosition>
    public let quote: ScopedReference<PriceObservation>?
    public let reportingRate: ExchangeRateBasis?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, position: ScopedReference<AssetPosition>,
        quote: ScopedReference<PriceObservation>? = nil, reportingRate: ExchangeRateBasis? = nil
    ) throws {
        try position.require(spaceID: metadata.spaceID)
        try quote?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.position = position
        self.quote = quote
        self.reportingRate = reportingRate
    }
}
