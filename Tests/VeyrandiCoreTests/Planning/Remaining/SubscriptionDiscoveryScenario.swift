import VeyrandiCore

/// Builds a ledger of merchant charges for the subscription discovery tests.
struct SubscriptionDiscoveryScenario {
    let finance: FinancialEngineFixture
    let merchant: Counterparty
    let euroUnit: AccountUnit
    private(set) var events: [LedgerEvent] = []
    private(set) var parts: [EventComponent] = []

    init() throws {
        finance = try FinancialEngineFixture()
        merchant = try Counterparty(metadata: finance.metadata, name: "Service")
        euroUnit = try AccountUnit(
            metadata: finance.metadata, account: .init(spaceID: finance.metadata.spaceID, id: finance.account.id),
            currency: .eur)
    }

    var reference: ScopedReference<Counterparty> {
        .init(spaceID: finance.metadata.spaceID, id: merchant.id)
    }

    /// Adds an expense charge on a date; a `sign` of `1` gives a positive movement, which is no charge.
    @discardableResult
    mutating func charge(
        _ amount: String, _ year: Int, _ month: Int, _ day: Int, currency: Currency = .usd, sign: Int = -1
    ) throws -> EventComponent {
        let money = try Money(amount, currency: currency)
        let part = try EventComponent(
            metadata: finance.metadata, purpose: .expense, amount: money, counterparty: reference)
        let movement = try AccountMovement(
            metadata: finance.metadata, component: .init(spaceID: finance.metadata.spaceID, id: part.id),
            unit: currency == .eur ? euroUnit : finance.unit, amount: sign < 0 ? money.negated() : money)
        events.append(
            try LedgerEvent(
                metadata: finance.metadata,
                dates: DateRoles(
                    financialDate: FinancialDate(year: year, month: month, day: day),
                    recordedAt: finance.metadata.createdAt),
                content: LedgerEventContent(components: [part], movements: [movement])))
        parts.append(part)
        return part
    }

    func evaluate(
        tracked: [SubscriptionActualLink] = [], dismissed: Set<SubscriptionPattern> = []
    ) throws -> [SubscriptionDiscoveryCandidate] {
        let ledger = try LedgerBook(
            spaceID: finance.metadata.spaceID, accounts: [finance.account], units: [finance.unit, euroUnit],
            openings: [finance.opening], events: events, catalog: .init(counterparties: [merchant]))
        let context = try FinancialCalculationContext(
            basis: finance.basis, cutoff: finance.day, reportingCurrency: .usd)
        let result = try SubscriptionDiscovery.evaluate(
            ledger: ledger, tracked: tracked, dismissed: dismissed, context: context, current: finance.basis)
        return result.value ?? []
    }

    func link(_ part: EventComponent, trashed: Bool = false) throws -> SubscriptionActualLink {
        let metadata = finance.metadata
        return try SubscriptionActualLink(
            metadata: trashed
                ? RecordMetadata.fixture(
                    spaceID: metadata.spaceID, createdAt: metadata.createdAt,
                    state: .trashed(removedAt: metadata.createdAt))
                : metadata,
            subscription: .init(spaceID: metadata.spaceID, id: EntityID<Subscription>()),
            actual: .init(spaceID: metadata.spaceID, id: part.id), share: part.amount)
    }
}
