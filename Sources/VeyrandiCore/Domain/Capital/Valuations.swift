public struct PriceObservation: DomainEntity, Hashable, Sendable {
    public static let stableTag = "PriceObservation"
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
