import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeCashBudgetUseTests {
    @Test func explicitClassifiedActualPreparesOneScopedConsumedUseWithoutChangingCash() throws {
        let fixture = try NativeEntryFixture()
        let cash = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let basis = try CalculationReadBasis(
            spaceID: fixture.space, principal: .init(), storeID: UUID(), storeGeneration: cash.generation,
            accessRevision: .init(spaceID: fixture.space, generation: .initial))
        let read = try FinancialEngineRead(ledger: cash, basis: basis)
        var owner = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: 13))
        owner.name = "Food"; owner.category = .named("Groceries"); owner.currency = .eur; owner.cycle = .weeks(1)
        let saved = try NativeCashBudgetPreparation.prepare(
            owner, read: read, deviceID: fixture.device, at: fixture.instant)
        let book = try cash.applying(saved.command, at: fixture.instant).book
        var current = try captured(book, basis: basis)
        var assignment = NativeCashBudgetAssignmentInput(
            budget: saved.source, period: saved.source.plan.periods[0], cutoff: fixture.day, timeZoneIdentifier: "UTC")
        assignment.source = .pool
        let assigned = try NativeCashBudgetAssignmentPreparation.prepare(
            assignment, amount: Money("100", currency: .eur), read: current, deviceID: fixture.device,
            at: fixture.instant)
        current = try captured(current.ledger.applying(assigned.command, at: fixture.instant).book, basis: basis)
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.category = .init(spaceID: fixture.space, id: saved.source.category.id)
        let entry = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("30", currency: .eur)), read: current,
            deviceID: fixture.device, instant: fixture.instant)
        current = try captured(current.ledger.applying(entry.command, at: fixture.instant).book, basis: basis)
        let actual = try #require(current.ledger.events.last)
        let component = try #require(actual.components.first)
        var input = NativeCashBudgetUseInput(
            budget: saved.source, period: saved.source.plan.periods[0], allocation: assigned.review.allocation,
            cutoff: fixture.day, timeZoneIdentifier: "UTC")
        #expect(input.choice == nil)
        input.choice = .consumed(event: actual, component: component.id)
        let prepared = try NativeCashBudgetUsePreparation.prepare(
            input, amount: Money("30", currency: .eur), read: current, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.command.identity.operationID == input.operationID)
        #expect(prepared.review.use.id == input.useID)
        #expect(prepared.review.use.kind == .consumed(.init(spaceID: fixture.space, id: component.id)))
        #expect(prepared.review.basis == current.basis)
        let accepted = try current.ledger.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.planning.uses == [prepared.review.use])
        #expect(accepted.events == current.ledger.events)
        #expect(accepted.openings == current.ledger.openings)

        // Owner decision 1: after the record is removed, the use stays, counts for nothing, and is named as a gap.
        let period = saved.source.plan.periods[0]
        func inactive(_ book: LedgerBook) throws -> [NativeInactiveLink] {
            let run = try NativeCashBudgetFunding.run(
                currency: .eur, read: captured(book, basis: basis), cutoff: fixture.day)
            return NativeCashBudgetFunding.inactiveUses(saved.source, period: period, run: run, book: book)
        }
        #expect(try inactive(accepted).isEmpty)
        let trash = try LedgerCommand(
            identity: .init(
                payloadDigest: "trash-event",
                expectedRevisions: [
                    .init(target: .event(.init(spaceID: fixture.space, id: actual.id)), revision: .initial)
                ]),
            operations: [.trashEvents([actual.id])], authorDeviceID: fixture.device)
        let removed = try accepted.applying(trash, at: fixture.instant.addingTimeInterval(60)).book
        let gaps = try inactive(removed)
        #expect(gaps.map(\.reason) == [.removedRecord])
        #expect(try gaps.map(\.amount) == [Money("30", currency: .eur)])
        #expect(gaps.map(\.recordDate) == [fixture.day])
        #expect(gaps.map(\.id) == [prepared.review.use.id.rawValue])
    }
    private func captured(_ book: LedgerBook, basis: CalculationReadBasis) throws -> FinancialEngineRead {
        try .init(
            ledger: book,
            basis: .init(
                spaceID: basis.spaceID, principal: basis.principal, storeID: basis.storeID,
                storeGeneration: book.generation,
                accessRevision: basis.accessRevision))
    }
}
