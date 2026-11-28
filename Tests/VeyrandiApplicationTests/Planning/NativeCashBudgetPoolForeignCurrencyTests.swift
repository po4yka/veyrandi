import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeCashBudgetPoolForeignCurrencyTests {
    let fixture: NativeEntryFixture
    let timeZone = "UTC"

    init() throws { fixture = try NativeEntryFixture() }

    private func openedWithDollars() throws -> (book: LedgerBook, unit: AccountUnit) {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let account = try Account(metadata: metadata, name: "Travel", type: .cash)
        let unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: fixture.space, id: account.id), currency: .usd)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("80", currency: .usd), date: fixture.day)
        let command = try fixture.command("dollars", [.account(account), .unit(unit), .opening(opening)])
        let book = try LedgerBook(spaceID: fixture.space)
            .applying(fixture.setup(), at: fixture.instant).book
            .applying(command, at: fixture.instant).book
        return (book, unit)
    }

    private func read(_ book: LedgerBook) throws -> FinancialEngineRead { try fixture.read(book) }

    @Test func aBalanceWithoutARateIsListedAsAnUnknownRateAndLeftOutOfThePool() throws {
        let (book, unit) = try openedWithDollars()
        let run = try NativeCashBudgetFunding.run(currency: .eur, read: read(book), cutoff: fixture.day)
        let pool = try NativeCashBudgetPool.make(run: run, book: book)
        #expect(pool.unknownRates == [.usd])
        #expect(Set(pool.included.map(\.id)) == [fixture.sourceUnit.id, fixture.destinationUnit.id])
        #expect(!pool.included.map(\.id).contains(unit.id))
        #expect(pool.unassigned == (try Money("600", currency: .eur)))
    }

    @Test func anAssignmentThatCannotBeConvertedHasNoKnownHeldTotalForItsGroup() throws {
        let opened = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var input = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: 27))
        input.name = "Trip"; input.category = .named("Trip"); input.currency = .eur; input.cycle = .weeks(1)
        let prepared = try NativeCashBudgetPreparation.prepare(
            input, read: read(opened), deviceID: fixture.device, at: fixture.instant)
        let book = try opened.applying(prepared.command, at: fixture.instant).book
        var assignment = NativeCashBudgetAssignmentInput(
            budget: prepared.source, period: prepared.source.plan.periods[0], cutoff: fixture.day,
            timeZoneIdentifier: timeZone)
        assignment.source = .pool
        let assigned = try NativeCashBudgetAssignmentPreparation.prepare(
            assignment, amount: Money("30", currency: .eur), read: read(book), deviceID: fixture.device,
            at: fixture.instant)
        let withAssignment = try book.applying(assigned.command, at: fixture.instant).book
        let run = try NativeCashBudgetFunding.run(currency: .usd, read: read(withAssignment), cutoff: fixture.day)
        let pool = try NativeCashBudgetPool.make(run: run, book: withAssignment)
        #expect(pool.heldByBudgets == nil)
        #expect(pool.heldByGoals == (try Money("0", currency: .usd)))
        #expect(pool.heldByPlans == (try Money("0", currency: .usd)))
        #expect(pool.unknownRates == [.eur])
        #expect(pool.included.isEmpty)
    }
}
