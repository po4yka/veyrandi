import Foundation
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
                    dates: .init(
                        financialDate: FinancialDate(year: 2026, month: index + 1, day: 1),
                        recordedAt: Date(timeIntervalSince1970: 0)),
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

    @Test func capturedInputsIncludeAccountMovementsWithTheirAmounts() throws {
        let fixture = try FinancialEngineFixture()
        let eventID = EntityID<LedgerEvent>()
        let componentID = EntityID<EventComponent>()
        let movementID = EntityID<AccountMovement>()
        func ledger(amount: String) throws -> LedgerBook {
            let money = try Money(amount, currency: .usd)
            let component = try EventComponent(
                id: componentID, metadata: fixture.metadata, purpose: .expense, amount: money)
            let movement = try AccountMovement(
                id: movementID, metadata: fixture.metadata,
                component: .init(spaceID: fixture.metadata.spaceID, id: componentID), unit: fixture.unit,
                amount: money.negated())
            let event = try LedgerEvent(
                id: eventID, metadata: fixture.metadata,
                dates: .init(financialDate: fixture.day, recordedAt: Date(timeIntervalSince1970: 0)),
                content: .init(components: [component], movements: [movement]))
            return try LedgerBook(
                spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
                openings: [fixture.opening], events: [event])
        }
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let first = try SubscriptionDiscovery.evaluate(
            ledger: ledger(amount: "10"), tracked: [], context: context, current: fixture.basis)
        let second = try SubscriptionDiscovery.evaluate(
            ledger: ledger(amount: "9"), tracked: [], context: context, current: fixture.basis)
        let pointer = EntityPointer(ScopedReference(spaceID: fixture.metadata.spaceID, id: movementID))
        let firstMovement = try #require(first.context.inputs.first { $0.reference == pointer })
        let secondMovement = try #require(second.context.inputs.first { $0.reference == pointer })
        #expect(firstMovement.values != secondMovement.values)
        #expect(first.context.inputs != second.context.inputs)
    }
}
