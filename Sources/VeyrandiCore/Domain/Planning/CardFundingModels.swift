public struct CardReserveBinding: DomainEntity, Hashable, Sendable {
    public static let stableTag = "CardReserveBinding"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let card: ScopedReference<AccountUnit>
    public let target: ScopedReference<FundingTarget>
    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        card: ScopedReference<AccountUnit>, target: ScopedReference<FundingTarget>
    ) throws {
        try card.require(spaceID: metadata.spaceID); try target.require(spaceID: metadata.spaceID)
        self.id = id; self.metadata = metadata; self.card = card; self.target = target
    }
}
public enum CardReserveAction: Hashable, Sendable {
    case purchase
    case repayment
    case refund(returnTo: ScopedReference<FundingTarget>?)
    case credit(returnTo: ScopedReference<FundingTarget>?)
}
public struct CardFundingAdjustment: Hashable, Sendable {
    public let amount: Money
    public let action: CardReserveAction
    public let confirmedProtectedRelease: Bool
    public let conversion: ExchangeRateBasis?
    public let confirmedReserveReductions: Set<ScopedReference<FundingTarget>>
    public init(
        amount: Money, action: CardReserveAction, confirmedProtectedRelease: Bool = false,
        confirmedReserveReductions: Set<ScopedReference<FundingTarget>> = [], conversion: ExchangeRateBasis? = nil
    ) throws {
        try amount.requirePositive()
        self.conversion = conversion
        self.amount = amount; self.action = action; self.confirmedProtectedRelease = confirmedProtectedRelease
        self.confirmedReserveReductions = confirmedReserveReductions
    }
}
public struct CardFundingRequest: Hashable, Sendable {
    public let binding: ScopedReference<CardReserveBinding>
    public let allocation: ScopedReference<FundingAllocation>
    public let actual: ScopedReference<EventComponent>
    public let adjustment: CardFundingAdjustment
    public init(
        binding: ScopedReference<CardReserveBinding>, allocation: ScopedReference<FundingAllocation>,
        actual: ScopedReference<EventComponent>, adjustment: CardFundingAdjustment
    ) {
        self.binding = binding; self.allocation = allocation; self.actual = actual; self.adjustment = adjustment
    }
}
public struct CardReserveLink: DomainEntity, Hashable, Sendable {
    public static let stableTag = "CardReserveLink"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let request: CardFundingRequest
    public let use: EntityID<FundingUse>
    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        request: CardFundingRequest, use: EntityID<FundingUse>
    ) {
        self.id = id; self.metadata = metadata; self.request = request; self.use = use
    }
}
public struct CardFundingRead: Hashable, Sendable {
    public let funding: FundingRead
    public let bindings: [CardReserveBinding]
    public let links: [CardReserveLink]
    public init(funding: FundingRead, bindings: [CardReserveBinding], links: [CardReserveLink] = []) {
        self.funding = funding; self.bindings = bindings; self.links = links
    }
}
public struct CardReserveSummary: Hashable, Sendable {
    public let read: CardFundingRead
    public let signedBalance: Money?
    public let debt: Money?
    public let credit: Money?
    public let reserve: ExactQuantity
    public let unreservedDebt: ExactQuantity?
    /// The shortage of the whole funding read: all allocations against all liquid cash.
    /// It is not the shortage of this card's reserve.
    public let readFundingShortage: ExactQuantity
}
