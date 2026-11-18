public enum BillSettlementKind: Hashable, Sendable {
    case received(ScopedReference<EventComponent>)
    case forgiven(reason: String)
    case disputed
}
public struct BillSettlement: DomainEntity, Hashable, Sendable {
    public static let stableTag = "BillSettlement"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let share: ScopedReference<BillShare>
    public let date: FinancialDate
    public let amount: Money
    public let kind: BillSettlementKind
    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        share: ScopedReference<BillShare>, date: FinancialDate, amount: Money, kind: BillSettlementKind
    ) throws {
        try share.require(spaceID: metadata.spaceID)
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        if case .received(let actual) = kind { try actual.require(spaceID: metadata.spaceID) }
        if case .forgiven(let reason) = kind { try PlanningValidation.name(reason) }
        self.id = id; self.metadata = metadata; self.share = share; self.date = date; self.amount = amount
        self.kind = kind
    }
}
public struct BillParties: Hashable, Sendable {
    public let participants: [BillParticipant]
    public let debts: [Debt]
    public init(participants: [BillParticipant], debts: [Debt] = []) {
        self.participants = participants; self.debts = debts
    }
}

public struct BillCalculationRead: Hashable, Sendable {
    public let source: FinancialLedgerRead
    public let bill: SplitBill
    public let parties: BillParties
    public var participants: [BillParticipant] { parties.participants }
    public var debts: [Debt] { parties.debts }
    public let shares: [BillShare]
    public let settlements: [BillSettlement]
    public init(
        source: FinancialLedgerRead, bill: SplitBill, parties: BillParties,
        shares: [BillShare], settlements: [BillSettlement] = []
    ) {
        self.source = source; self.bill = bill; self.parties = parties
        self.shares = shares; self.settlements = settlements
    }
}
public struct BillParticipantSummary: Hashable, Sendable {
    public let participant: ScopedReference<BillParticipant>
    public let personal: Bool
    public let original: ExactQuantity
    public let received: ExactQuantity
    public let forgiven: ExactQuantity
    public let outstanding: ExactQuantity
    public let disputed: ExactQuantity
}
public struct BillSummary: Hashable, Sendable {
    public let read: BillCalculationRead
    public let personalCost: ExactQuantity
    public let receivable: ExactQuantity
    /// Converted received amounts of non-personal shares.
    /// personalCost + receivable + receivedTotal + forgivenTotal equals the converted shares.
    public let receivedTotal: ExactQuantity
    /// Sum of the converted forgiven amounts of non-personal shares.
    public let forgivenTotal: ExactQuantity
    public let participants: [BillParticipantSummary]
}
