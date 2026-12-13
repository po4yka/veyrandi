public struct RefundCoverageBasis: Hashable, Sendable {
    public let purchaseMoney: Money
    public let conversionBasis: ExchangeRateBasis?
    public init(purchaseMoney: Money, conversionBasis: ExchangeRateBasis? = nil) throws {
        try purchaseMoney.requirePositive()
        try purchaseMoney.requireEntryPrecision()
        self.purchaseMoney = purchaseMoney
        self.conversionBasis = conversionBasis
    }
}

public struct RefundAllocation: Hashable, Sendable {
    public let refund: ScopedReference<EventComponent>
    public let purchase: ScopedReference<EventComponent>?
    public let amount: Money
    public let coverageBasis: RefundCoverageBasis?

    public init(
        refund: ScopedReference<EventComponent>, purchase: ScopedReference<EventComponent>? = nil,
        amount: Money, coverageBasis: RefundCoverageBasis? = nil
    ) throws {
        try purchase?.require(spaceID: refund.spaceID)
        guard purchase != refund else { throw DomainValidationError.invalidValue("refund self coverage") }
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        guard (purchase == nil) == (coverageBasis == nil) else {
            throw DomainValidationError.invalidValue("refund purchase coverage basis")
        }
        if let basis = coverageBasis { try Self.validateConversion(basis, amount: amount) }
        self.refund = refund
        self.purchase = purchase
        self.amount = amount
        self.coverageBasis = coverageBasis
    }

    private static func validateConversion(_ basis: RefundCoverageBasis, amount: Money) throws {
        if basis.purchaseMoney.currency == amount.currency {
            guard basis.conversionBasis == nil else {
                throw DomainValidationError.invalidValue("refund conversion basis")
            }
            guard basis.purchaseMoney == amount else {
                throw DomainValidationError.invalidValue("refund coverage amount")
            }
        } else {
            guard let rate = basis.conversionBasis,
                rate.pair == CurrencyPair(source: basis.purchaseMoney.currency, destination: amount.currency)
            else { throw DomainValidationError.missingReference("refund conversion") }
            let converted = try MoneyCalculations.converted(basis.purchaseMoney, using: rate).money
            guard converted == amount else { throw DomainValidationError.invalidValue("refund converted coverage") }
        }
    }
}

public struct RefundLink: Hashable, DomainEntity {
    public static let stableTag = "RefundLink"
    public let id: EntityID<RefundLink>
    public let metadata: RecordMetadata
    public let allocation: RefundAllocation
    public var refund: ScopedReference<EventComponent> { allocation.refund }
    public var purchase: ScopedReference<EventComponent>? { allocation.purchase }
    public var amount: Money { allocation.amount }

    public init(
        id: EntityID<RefundLink> = .init(), metadata: RecordMetadata, allocation: RefundAllocation, received: Money
    ) throws {
        try allocation.refund.require(spaceID: metadata.spaceID)
        try received.requirePositive()
        guard allocation.amount.currency == received.currency else { throw DomainValidationError.currencyMismatch }
        guard allocation.amount.amount <= received.amount else {
            throw DomainValidationError.outOfRange("refund allocation")
        }
        self.id = id
        self.metadata = metadata
        self.allocation = allocation
    }

    public static func excess(
        of links: [Self], purchase: ScopedReference<EventComponent>, cost: Money
    ) throws -> Money {
        var covered = Money(.zero, currency: cost.currency)
        for link in links where link.purchase == purchase && link.metadata.state.hasFinancialEffect {
            covered = try covered.adding(link.allocation.coverageBasis?.purchaseMoney ?? link.amount)
        }
        let difference = try covered.subtracting(cost)
        return difference.isPositive ? difference : Money(.zero, currency: cost.currency)
    }

    public static func validateAllocations(
        _ links: [Self], refund: ScopedReference<EventComponent>, received: Money
    ) throws {
        try received.requirePositive()
        try received.requireEntryPrecision()
        guard Set(links.map(\.id)).count == links.count else { throw DomainValidationError.duplicateIdentity }
        var total = Money(.zero, currency: received.currency)
        var coveredPurchases: Set<ScopedReference<EventComponent>> = []
        for link in links {
            try link.metadata.require(spaceID: refund.spaceID)
            guard link.refund == refund else { throw DomainValidationError.missingReference("refund allocation owner") }
            try link.amount.require(currency: received.currency)
            guard link.metadata.state.hasFinancialEffect else { continue }
            if let purchase = link.purchase, !coveredPurchases.insert(purchase).inserted {
                throw DomainValidationError.invalidValue("duplicate refund coverage")
            }
            total = try total.adding(link.amount)
        }
        guard total.amount <= received.amount else { throw DomainValidationError.outOfRange("refund allocations") }
    }
}

extension LedgerEvent {
    func validateRefundOwners() throws {
        let links = content.annotations.refundLinks
        guard !links.isEmpty else { return }
        guard Set(links.map(\.id)).count == links.count else { throw DomainValidationError.duplicateIdentity }
        let groups = Dictionary(grouping: links, by: \.refund)
        for (refund, allocations) in groups {
            try refund.require(spaceID: metadata.spaceID)
            guard let component = components.first(where: { $0.id == refund.id && $0.purpose == .refund }) else {
                throw DomainValidationError.missingReference("refund component")
            }
            try RefundLink.validateAllocations(allocations, refund: refund, received: component.amount)
        }
    }
}

extension LedgerEvent {
    func removingRefundCoverage(of removed: Set<EntityID<EventComponent>>) throws -> LedgerEvent {
        let basis = content.annotations
        let links = basis.refundLinks.filter { $0.purchase.map { !removed.contains($0.id) } ?? true }
        guard links.count != basis.refundLinks.count else { return self }
        return try .init(
            id: id, metadata: metadata, dates: dates,
            content: .init(
                components: components, movements: movements, classifications: content.classifications,
                tagLinks: content.tagLinks,
                annotations: .init(
                    note: basis.note, conversionRates: basis.conversionRates,
                    transferTopology: basis.transferTopology, excludedFromReports: basis.excludedFromReports,
                    place: basis.place, settles: basis.settles, refundLinks: links)), bankImportRow: bankImportRow,
            origin: origin)
    }
}
