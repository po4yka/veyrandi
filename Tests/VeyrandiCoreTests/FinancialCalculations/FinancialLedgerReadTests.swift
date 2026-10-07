import Foundation
import Testing
import VeyrandiCore

@Suite struct FinancialLedgerReadTests {
    @Test(.timeLimit(.minutes(1))) func resolvingEveryComponentOfALargeLedgerIsLinear() throws {
        let base = try FinancialEngineFixture()
        let events = try (0..<20_000).map { _ in try base.expense("1") }
        let read = try ledgerRead(base, events: events)
        let clock = ContinuousClock()
        let elapsed = try clock.measure {
            for event in events {
                let component = try #require(event.components.first)
                let resolved = try read.component(.init(spaceID: base.metadata.spaceID, id: component.id))
                #expect(resolved.event.id == event.id)
            }
        }
        #expect(elapsed < .seconds(10))
    }

    @Test func aTrashedEventHidesItsComponentAndAFutureOneThrows() throws {
        let base = try FinancialEngineFixture()
        let trashedMetadata = try RecordMetadata(
            spaceID: base.metadata.spaceID, createdAt: base.metadata.createdAt,
            state: .trashed(removedAt: base.metadata.createdAt))
        let live = try base.expense("5")
        let money = try Money("7", currency: .usd)
        let trashedComponent = try EventComponent(metadata: trashedMetadata, purpose: .expense, amount: money)
        let trashedMovement = try AccountMovement(
            metadata: trashedMetadata, component: .init(spaceID: base.metadata.spaceID, id: trashedComponent.id),
            unit: base.unit, amount: money.negated())
        let trashed = try LedgerEvent(
            metadata: trashedMetadata, dates: live.dates,
            content: .init(components: [trashedComponent], movements: [trashedMovement]))
        let future = try base.expense("9", on: base.day.adding(days: 3))
        let read = try ledgerRead(base, events: [live, trashed, future])
        let space = base.metadata.spaceID

        let found = try read.component(.init(spaceID: space, id: try #require(live.components.first).id))
        #expect(found.event.id == live.id)
        #expect(throws: DomainValidationError.missingReference("effective actual component")) {
            try read.component(.init(spaceID: space, id: try #require(trashed.components.first).id))
        }
        let futureReference = ScopedReference<EventComponent>(
            spaceID: space, id: try #require(future.components.first).id)
        #expect(throws: DomainValidationError.invalidState("future actual")) { try read.component(futureReference) }
        #expect(try read.component(futureReference, includeFuture: true).event.id == future.id)
    }

    private func ledgerRead(_ base: FinancialEngineFixture, events: [LedgerEvent]) throws -> FinancialLedgerRead {
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: events)
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        return try FinancialLedgerRead(context: context, ledger: ledger)
    }
}
