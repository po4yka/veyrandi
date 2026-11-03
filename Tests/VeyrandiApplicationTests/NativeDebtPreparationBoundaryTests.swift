import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Debt preparation boundaries: incomplete input, scope, currency, and edits of the original")
struct NativeDebtPreparationBoundaryTests {
    private func owned(_ fixture: NativeEntryFixture) throws -> (book: LedgerBook, source: DebtPlan) {
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Personal loan", direction: .owed, principal: Money("100", currency: .eur)))
        let plan = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        let book = try setup.applying(fixture.command("debt", [.debt(plan)]), at: fixture.instant).book
        return (book, try #require(book.capital.debts.first))
    }

    @Test func editingKeepsIdentityCurrencyAndCreationAndRequiresTheCurrentRevision() throws {
        let fixture = try NativeEntryFixture()
        let (book, source) = try owned(fixture)
        var input = try NativeDebtInput(editing: source)
        #expect(input.debtID == source.debt.id && input.original == source)
        #expect(input.name == "Personal loan" && input.direction == .owed && input.currency == .eur)
        #expect(input.opened == fixture.day && input.policy == source.policy)
        input.name = "Family loan"
        let later = fixture.instant.addingTimeInterval(60)
        let prepared = try NativeDebtPreparation.prepare(
            input, principal: Money("120", currency: .eur), read: fixture.read(book), deviceID: fixture.device,
            at: later)
        #expect(prepared.source.debt.id == source.debt.id)
        #expect(prepared.source.debt.metadata.createdAt == fixture.instant)
        #expect(prepared.command.identity.expectedRevisions.map(\.revision) == [source.debt.metadata.revision])
        let accepted = try book.applying(prepared.command, at: later).book
        let edited = try #require(accepted.capital.debts.first)
        #expect(accepted.capital.debts.count == 1)
        #expect(edited.debt.definition.name == "Family loan")
        #expect(edited.debt.definition.principal == (try Money("120", currency: .eur)))
        #expect(accepted.events == book.events)
    }

    @Test func anInactiveDebtCannotOpenForEditing() throws {
        let fixture = try NativeEntryFixture()
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant, state: .archived),
            definition: .init(name: "Closed loan", direction: .owed, principal: Money("100", currency: .eur)))
        let plan = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        #expect(throws: DomainValidationError.invalidState("inactive debt")) {
            try NativeDebtInput(editing: plan)
        }
    }

    @Test func incompleteForeignOrMismatchedInputNeverProducesACommand() throws {
        let fixture = try NativeEntryFixture()
        let (book, _) = try owned(fixture)
        let read = try fixture.read(book)
        let principal = try Money("100", currency: .eur)
        var input = NativeDebtInput(spaceID: fixture.space, opened: fixture.day)
        input.name = "Personal loan"; input.direction = .owed; input.policy = .init(accrual: .interestFree)
        #expect(throws: DomainValidationError.invalidValue("incomplete debt")) {
            try NativeDebtPreparation.prepare(
                input, principal: principal, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        input.currency = .usd
        #expect(throws: DomainValidationError.currencyMismatch) {
            try NativeDebtPreparation.prepare(
                input, principal: principal, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        var foreign = NativeDebtInput(spaceID: SpaceID(), opened: fixture.day)
        foreign.name = "Personal loan"; foreign.direction = .owed; foreign.currency = .eur
        foreign.policy = .init(accrual: .interestFree)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeDebtPreparation.prepare(
                foreign, principal: principal, read: read, deviceID: fixture.device, at: fixture.instant)
        }
    }

    @Test func anEditOfADebtThatIsNotInTheBookIsAConflict() throws {
        let fixture = try NativeEntryFixture()
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Unsaved loan", direction: .owed, principal: Money("100", currency: .eur)))
        let unsaved = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        let input = try NativeDebtInput(editing: unsaved)
        #expect(throws: DomainValidationError.conflict) {
            try NativeDebtPreparation.prepare(
                input, principal: Money("100", currency: .eur), read: fixture.read(setup), deviceID: fixture.device,
                at: fixture.instant)
        }
    }
}
