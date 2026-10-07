import Testing
import VeyrandiCore

struct RemainingDiscoveryTests {
    @Test func discoveryUsesExactEvenMedianAndRetainsDismissalIdentity() throws {
        let fixture = try FinancialEngineFixture()
        let merchant = try Counterparty(metadata: fixture.metadata, name: "Service")
        let reference = ScopedReference<Counterparty>(spaceID: fixture.metadata.spaceID, id: merchant.id)
        var events: [LedgerEvent] = []
        for (index, price) in ["10", "20", "30", "40"].enumerated() {
            let part = try EventComponent(
                metadata: fixture.metadata, purpose: .expense,
                amount: Money(price, currency: .usd), counterparty: reference)
            let movement = try AccountMovement(
                metadata: fixture.metadata,
                component: .init(spaceID: fixture.metadata.spaceID, id: part.id), unit: fixture.unit,
                amount: part.amount.negated())
            events.append(
                try LedgerEvent(
                    metadata: fixture.metadata,
                    dates: .init(financialDate: FinancialDate(year: 2026, month: index + 1, day: 1)),
                    content: .init(components: [part], movements: [movement])))
        }
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: events, catalog: .init(counterparties: [merchant]))
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let result = try SubscriptionDiscovery.evaluate(
            ledger: ledger, tracked: [], context: context, current: fixture.basis)
        let candidate = try #require(result.value?.first)
        #expect(candidate.chargeRange.target?.amount == (try ExactDecimal("25")))
        #expect(candidate.pattern.cadence == .months(1))
        let dismissed = try SubscriptionDiscovery.evaluate(
            ledger: ledger, tracked: [], dismissed: [candidate.pattern],
            context: context, current: fixture.basis)
        #expect(dismissed.value?.isEmpty == true)
    }
}
