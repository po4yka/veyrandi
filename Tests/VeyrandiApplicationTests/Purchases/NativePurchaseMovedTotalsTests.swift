import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// The goal funding that skipped purchases moved: only the allocations that the book still holds count, with one
/// total for each currency. Amounts: 45.00 and 30.00 held, 20.00 to a missing allocation, 15.00 to a trashed one.
@Suite("Native purchase funding moved to goals")
struct NativePurchaseMovedTotalsTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func moved(_ price: String, to allocation: EntityID<FundingAllocation>) throws -> NativePurchaseWait {
        var wait = try NativePurchaseWait(
            name: "Lamp", price: fixture.money(price), category: nil, startedAt: fixture.berlin(10, 1, 9, 0),
            tierDays: 1, timeZoneIdentifier: "Europe/Berlin")
        wait.movedToGoal = .init(allocation: allocation, amount: try fixture.money(price))
        try wait.decide(.skipped, desire: nil, at: fixture.berlin(10, 10, 9, 0))
        return wait
    }

    @Test("Held allocations add up in one currency; missing and trashed allocations do not count")
    func onlyHeldFundingCounts() throws {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.entry.instant)
        let removal = fixture.entry.instant.addingTimeInterval(60)
        let trashed = try RecordMetadata(
            spaceID: fixture.space, createdAt: fixture.entry.instant, updatedAt: removal,
            state: .trashed(removedAt: removal))
        let target = try FundingTarget(
            metadata: metadata, name: "Trip", definition: .init(purpose: .goal, target: fixture.money("1000.00")))
        let reference = ScopedReference<FundingTarget>(spaceID: fixture.space, id: target.id)
        let goal = try SavingsGoal(metadata: metadata, target: reference)
        func allocation(_ amount: String, _ record: RecordMetadata) throws -> FundingAllocation {
            try FundingAllocation(
                metadata: record, target: reference, assignment: .init(money: fixture.money(amount), source: .pool))
        }
        let first = try allocation("45.00", metadata)
        let second = try allocation("30.00", metadata)
        let removed = try allocation("15.00", trashed)
        let book = try LedgerBook(
            spaceID: fixture.space,
            planning: .init(targets: [target], goals: [goal], allocations: [first, second, removed]))
        let waits = try [
            moved("45.00", to: first.id), moved("30.00", to: second.id), moved("20.00", to: EntityID()),
            moved("15.00", to: removed.id),
        ]
        #expect(try NativePurchaseReminders.moved(waits, ledger: book) == [try fixture.money("75.00")])
    }

    @Test("Waits that moved nothing give no totals")
    func nothingMoved() throws {
        let book = try LedgerBook(spaceID: fixture.space)
        let kept = try NativePurchaseWait(
            name: "Chair", price: fixture.money("60.00"), category: nil, startedAt: fixture.berlin(10, 1, 9, 0),
            tierDays: 1, timeZoneIdentifier: "Europe/Berlin")
        #expect(try NativePurchaseReminders.moved([], ledger: book).isEmpty)
        #expect(try NativePurchaseReminders.moved([kept], ledger: book).isEmpty)
    }
}
