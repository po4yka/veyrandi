import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeCashBudgetPreparationTests {
    @Test func explicitCategoryEnvelopeHasTwoPeriodsWithoutAssigningCash() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try FinancialEngineRead(
            ledger: book,
            basis: .init(
                spaceID: fixture.space,
                principal: .init(), storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: fixture.space, generation: .initial)))
        var input = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day,
            horizonEnd: try fixture.day.adding(days: 13))
        #expect(input.category == nil)
        #expect(input.currency == nil)
        input.name = "Food envelope"
        input.category = .named("Groceries")
        input.currency = .eur
        input.cycle = .weeks(1)
        let prepared = try NativeCashBudgetPreparation.prepare(
            input, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.command.identity.operationID == input.operationID)
        #expect(prepared.source.plan.budget.definition.mode == .cashAssignment)
        #expect(prepared.source.plan.periods.count == 2)
        #expect(prepared.source.plan.schedule.limit == nil)
        #expect(prepared.source.plan.schedule.rollover.mode == .none)
        #expect(prepared.source.target.definition.purpose == .envelope)
        #expect(prepared.source.category.name == "Groceries")
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.catalog.categories == [prepared.source.category])
        #expect(accepted.planning.targets == [prepared.source.target])
        #expect(accepted.planning.budgets == [prepared.source.plan])
        #expect(accepted.planning.allocations.isEmpty)
        #expect(accepted.events == book.events)
        #expect(accepted.openings == book.openings)
    }
}
