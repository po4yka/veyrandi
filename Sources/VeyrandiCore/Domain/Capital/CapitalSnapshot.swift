public enum CapitalSnapshotOrigin: String, Hashable, Sendable, CaseIterable {
    case monthEnd
    case saved
    case imported
}

public struct CapitalSnapshot: DomainEntity, Hashable, Sendable {
    public static let stableTag = "CapitalSnapshot"

    public struct Estimates: Hashable, Sendable {
        public let assets: Bool
        public let liabilities: Bool
        public let netWorth: Bool

        public init(assets: Bool, liabilities: Bool, netWorth: Bool) {
            self.assets = assets
            self.liabilities = liabilities
            self.netWorth = netWorth
        }

        public static let exact = Self(assets: false, liabilities: false, netWorth: false)
    }

    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let date: FinancialDate
    public let origin: CapitalSnapshotOrigin
    public let currency: Currency
    public let assets: Money?
    public let liabilities: Money?
    public let netWorth: Money?
    public let estimates: Estimates

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, date: FinancialDate, origin: CapitalSnapshotOrigin,
        currency: Currency, assets: Money?, liabilities: Money?, netWorth: Money?, estimates: Estimates
    ) throws {
        for value in [assets, liabilities, netWorth].compactMap(\.self) { try value.require(currency: currency) }
        guard !estimates.assets || assets != nil, !estimates.liabilities || liabilities != nil,
            !estimates.netWorth || netWorth != nil
        else { throw DomainValidationError.invalidValue("capital snapshot estimate") }
        self.estimates = estimates
        self.id = id; self.metadata = metadata; self.date = date; self.origin = origin; self.currency = currency
        self.assets = assets; self.liabilities = liabilities; self.netWorth = netWorth
    }
}
