public enum CashReceiptOrigin: Hashable, Sendable {
    case received(movement: ScopedReference<AccountMovement>, date: FinancialDate)
    case unknownOpening(ScopedReference<AccountOpening>)
    case unknownMovement(ScopedReference<AccountMovement>)
    /// Spending that no earlier cash covered. A later receipt clears the deficit but not this record.
    case unmatchedSpending(ScopedReference<AccountMovement>)
    public var date: FinancialDate? {
        if case .received(_, let date) = self { return date }
        return nil
    }
}

public struct CashRetentionLot: Hashable, Sendable {
    public let origin: CashReceiptOrigin
    public let unit: ScopedReference<AccountUnit>
    public let amount: ExactQuantity
}

public struct CashRetentionConsumption: Hashable, Sendable {
    public let lot: CashRetentionLot
    public let movement: ScopedReference<AccountMovement>
    public let event: ScopedReference<LedgerEvent>
    public let date: FinancialDate
    public let purpose: ComponentPurpose
    public let ageDays: Int?
}

public struct CashRetentionCurrencySummary: Hashable, Sendable {
    public let currency: Currency
    public let knownConsumed: ExactQuantity
    public let unknownConsumed: ExactQuantity
    public let unmatchedConsumed: ExactQuantity
    public let weightedAgeDays: ExactRational?
    public let retained: ExactQuantity
}

public struct CashRetentionDeficit: Hashable, Sendable {
    public let unit: ScopedReference<AccountUnit>
    public let amount: ExactQuantity
}

public struct CashRetentionRequest: Hashable, Sendable {
    public let window: FinancialDateRange
    public let receiptPurposes: Set<ComponentPurpose>
    public let spendingPurposes: Set<ComponentPurpose>
    public let maximumEvents: Int
    public let transferWeights: [EntityID<AccountMovement>: ExactRational]
    public init(
        window: FinancialDateRange, receiptPurposes: Set<ComponentPurpose> = [.income, .refund, .interest],
        spendingPurposes: Set<ComponentPurpose> = [.expense, .fee, .interest, .retainedDeposit],
        maximumEvents: Int = 100000, transferWeights: [EntityID<AccountMovement>: ExactRational] = [:]
    ) throws {
        guard !receiptPurposes.isEmpty, !spendingPurposes.isEmpty,
            !receiptPurposes.contains(.transferPrincipal), !spendingPurposes.contains(.transferPrincipal),
            (1...100000).contains(maximumEvents)
        else { throw DomainValidationError.invalidValue("cash retention policy") }
        self.window = window
        self.receiptPurposes = receiptPurposes
        self.spendingPurposes = spendingPurposes
        guard transferWeights.values.allSatisfy(\.isPositive) else {
            throw DomainValidationError.invalidValue("cash transfer weights")
        }
        self.transferWeights = transferWeights
        self.maximumEvents = maximumEvents
    }
}

public struct CashRetentionResult: Hashable, Sendable {
    public let read: CashRetentionRead
    public let request: CashRetentionRequest
    public let remaining: [CashRetentionLot]
    public let consumed: [CashRetentionConsumption]
    public let summaries: [CashRetentionCurrencySummary]
    public let deficits: [CashRetentionDeficit]
}
