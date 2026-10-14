import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetPreparationTests {
    @Test func explicitChoicesPrepareOneAnchoredScopedCommand() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let owner = try LocalIdentity(displayName: "Synthetic budget owner")
        let read = try FinancialEngineRead(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id,
                storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
        var input = NativeBudgetInput(
            spaceID: book.spaceID, anchor: fixture.day,
            horizonEnd: try fixture.day.adding(days: 27))
        #expect(input.currency == nil)
        input.name = "Fortnight"; input.currency = .eur; input.cycle = .weeks(2); input.rollover = .signed
        let prepared = try NativeBudgetPreparation.prepare(
            input, amounts: .init(limit: Money("150", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.command.identity.operationID == input.operationID)
        #expect(prepared.expectedGeneration == read.ledger.generation)
        #expect(prepared.plan.periods.count == 2)
        #expect(prepared.plan.schedule.cycle == .weeks(2))
        let accepted = try read.ledger.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.planning.budgets == [prepared.plan])
        #expect(accepted.openings == read.ledger.openings)
        #expect(accepted.events.isEmpty)
    }

    @Test func correctionRetainsIdentitiesAndRejectsChangedOriginal() throws {
        let fixture = try NativeEntryFixture()
        let start = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var input = NativeBudgetInput(
            spaceID: start.spaceID, anchor: fixture.day,
            horizonEnd: try fixture.day.adding(days: 27))
        input.name = "Fortnight"; input.currency = .eur; input.cycle = .weeks(2); input.rollover = .signed
        let first = try NativeBudgetPreparation.prepare(
            input, amounts: .init(limit: Money("150", currency: .eur)),
            read: read(start), deviceID: fixture.device, at: fixture.instant)
        let saved = try start.applying(first.command, at: fixture.instant).book
        let original = try #require(saved.planning.budgets.first)
        var edit = try NativeBudgetInput(editing: original)
        edit.name = "Corrected"
        let correction = try NativeBudgetPreparation.prepare(
            edit, amounts: .init(limit: Money("200", currency: .eur)),
            read: read(saved), deviceID: fixture.device, at: fixture.instant.addingTimeInterval(1))
        #expect(correction.plan.budget.id == original.budget.id)
        #expect(correction.plan.periods.map(\.id) == original.periods.map(\.id))
        #expect(correction.plan.schedule.rollover.revision == original.schedule.rollover.revision)
        let corrected = try saved.applying(correction.command, at: fixture.instant.addingTimeInterval(1)).book
        #expect(throws: DomainValidationError.conflict) {
            try NativeBudgetPreparation.prepare(
                edit, amounts: .init(limit: Money("300", currency: .eur)),
                read: read(corrected), deviceID: fixture.device, at: fixture.instant.addingTimeInterval(2))
        }
    }

    @Test func explicitCurrencyScopeAndPolicyAreRequired() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space)
        let current = try read(book)
        var input = NativeBudgetInput(
            spaceID: fixture.space, anchor: fixture.day,
            horizonEnd: try fixture.day.adding(days: 27))
        input.name = "Fortnight"
        let amount = try NativeBudgetAmounts(limit: Money("150", currency: .eur))
        #expect(throws: DomainValidationError.missingReference("budget currency")) {
            try NativeBudgetPreparation.prepare(
                input, amounts: amount, read: current,
                deviceID: fixture.device, at: fixture.instant)
        }
        input.currency = .usd
        #expect(throws: DomainValidationError.currencyMismatch) {
            try NativeBudgetPreparation.prepare(
                input, amounts: amount, read: current,
                deviceID: fixture.device, at: fixture.instant)
        }
        input.currency = .eur
        let cap = try NativeBudgetAmounts(limit: amount.limit, cap: Money("10", currency: .eur))
        #expect(throws: DomainValidationError.invalidValue("cap without rollover")) {
            try NativeBudgetPreparation.prepare(
                input, amounts: cap, read: current,
                deviceID: fixture.device, at: fixture.instant)
        }
        var foreign = NativeBudgetInput(spaceID: SpaceID(), anchor: fixture.day, horizonEnd: fixture.day)
        foreign.name = "Foreign"; foreign.currency = .eur
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeBudgetPreparation.prepare(
                foreign, amounts: amount, read: current,
                deviceID: fixture.device, at: fixture.instant)
        }
    }

    private func read(_ book: LedgerBook) throws -> FinancialEngineRead {
        let owner = try LocalIdentity(displayName: "Synthetic budget owner")
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(),
                storeGeneration: book.generation, accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }
}
