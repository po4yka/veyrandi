public struct SplitBill: DomainEntity, Hashable, Sendable {
    public static let stableTag = "SplitBill"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let name: String
    public let actual: ScopedReference<EventComponent>
    public let total: Money

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, name: String,
        actual: ScopedReference<EventComponent>, total: Money
    ) throws {
        try PlanningValidation.name(name)
        try actual.require(spaceID: metadata.spaceID)
        try total.requirePositive()
        try total.requireEntryPrecision()
        self.id = id
        self.metadata = metadata
        self.name = name
        self.actual = actual
        self.total = total
    }

    public func reconciledShares(_ shares: [BillShare]) throws -> Money {
        try PlanningValidation.unique(shares.map(\.id))
        for share in shares {
            try share.metadata.require(spaceID: metadata.spaceID)
            guard share.bill.id == id else { throw DomainValidationError.missingReference("split bill") }
        }
        let effective = shares.filter { $0.metadata.state.hasFinancialEffect }
        try PlanningValidation.unique(effective.map(\.participant))
        let sum = try PlanningValidation.total(effective.map(\.amount), currency: total.currency)
        guard sum == total else { throw DomainValidationError.invalidValue("bill shares total") }
        return sum
    }
}

public struct BillParticipant: DomainEntity, Hashable, Sendable {
    public static let stableTag = "BillParticipant"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let bill: ScopedReference<SplitBill>
    public let name: String
    public let counterparty: ScopedReference<Counterparty>?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, bill: ScopedReference<SplitBill>,
        name: String, counterparty: ScopedReference<Counterparty>? = nil
    ) throws {
        try bill.require(spaceID: metadata.spaceID)
        try counterparty?.require(spaceID: metadata.spaceID)
        try PlanningValidation.name(name)
        self.id = id
        self.metadata = metadata
        self.bill = bill
        self.name = name
        self.counterparty = counterparty
    }
}

public struct BillShareDefinition: Hashable, Sendable {
    public let participant: ScopedReference<BillParticipant>
    public let amount: Money
    public let personal: Bool
    public let receivable: ScopedReference<Debt>?

    public init(
        participant: ScopedReference<BillParticipant>, amount: Money, personal: Bool,
        receivable: ScopedReference<Debt>? = nil
    ) throws {
        try PlanningValidation.nonnegative(amount)
        try amount.requireEntryPrecision()
        guard !personal || receivable == nil else {
            throw DomainValidationError.invalidValue("personal bill receivable")
        }
        self.participant = participant
        self.amount = amount
        self.personal = personal
        self.receivable = receivable
    }
}

public struct BillShare: DomainEntity, Hashable, Sendable {
    public static let stableTag = "BillShare"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let bill: ScopedReference<SplitBill>
    public let definition: BillShareDefinition
    public var participant: ScopedReference<BillParticipant> { definition.participant }
    public var amount: Money { definition.amount }

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, bill: ScopedReference<SplitBill>,
        definition: BillShareDefinition
    ) throws {
        try bill.require(spaceID: metadata.spaceID)
        try definition.participant.require(spaceID: metadata.spaceID)
        try definition.receivable?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.bill = bill
        self.definition = definition
    }
}
