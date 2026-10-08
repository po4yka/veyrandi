import Foundation
import Testing
import VeyrandiCore

@Suite struct FinancialLedgerReadTests {
    @Test(.timeLimit(.minutes(1))) func resolvingEveryComponentOfALargeLedgerIsLinear() throws {
        let base = try FinancialEngineFixture()
        let events = try (0..<20_000).map { _ in try base.expense("1") }
        let read = try ledgerRead(base, events: events)
        for event in events {
            let component = try #require(event.components.first)
            let resolved = try read.component(.init(spaceID: base.metadata.spaceID, id: component.id))
            #expect(resolved.event.id == event.id)
        }
    }

    @Test func aTrashedEventHidesItsComponentAndAFutureOneThrows() throws {
        let base = try FinancialEngineFixture()
        let live = try base.expense("5")
        let trashed = try base.expense("7")
        let future = try base.expense("9", on: base.day.adding(days: 3))
        let empty = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit], openings: [base.opening])
        let created = try empty.applying(
            command("create", [.event(live), .event(trashed), .event(future)]), at: base.metadata.createdAt
        ).book
        let target = LedgerEntityReference.event(.init(spaceID: base.metadata.spaceID, id: trashed.id))
        let book = try created.applying(
            command("remove", [.trashEvents([trashed.id])], revisions: [.init(target: target, revision: .initial)]),
            at: base.metadata.createdAt
        ).book
        let basis = try CalculationReadBasis(
            spaceID: base.basis.spaceID, principal: base.basis.principal, storeID: base.basis.storeID,
            storeGeneration: book.generation, accessRevision: base.basis.accessRevision)
        let read = try FinancialLedgerRead(
            context: try FinancialCalculationContext(basis: basis, cutoff: base.day, reportingCurrency: .usd),
            ledger: book)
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

    private func command(
        _ label: String, _ operations: [LedgerCommandOperation], revisions: [ExpectedLedgerRevision] = []
    ) throws -> LedgerCommand {
        try LedgerCommand(
            identity: CommandIdentity(payloadDigest: label, expectedRevisions: revisions),
            operations: operations, authorDeviceID: UUID())
    }

    private func ledgerRead(_ base: FinancialEngineFixture, events: [LedgerEvent]) throws -> FinancialLedgerRead {
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: events)
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        return try FinancialLedgerRead(context: context, ledger: ledger)
    }
}
