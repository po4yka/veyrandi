import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlanFundingHeldTests {
    @Test("Money held for a plan leaves out allocations in the trash")
    func trashedAllocationsAreNotHeld() throws {
        let space = SpaceID()
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        let plan = NativePlan(name: "Move", kind: .relocation, createdAt: instant, updatedAt: instant)
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let removal = instant.addingTimeInterval(60)
        let trashed = try RecordMetadata(
            spaceID: space, createdAt: instant, updatedAt: removal, state: .trashed(removedAt: removal))
        let target = try FundingTarget(
            id: plan.fundingTarget, metadata: metadata, name: plan.name, definition: .init(purpose: .plan))
        let reference = ScopedReference<FundingTarget>(spaceID: space, id: target.id)
        func allocation(_ amount: String, _ record: RecordMetadata) throws -> FundingAllocation {
            try FundingAllocation(
                metadata: record, target: reference,
                assignment: .init(money: Money(amount, currency: .eur), source: .pool))
        }
        let book = try LedgerBook(
            spaceID: space,
            planning: .init(targets: [target], allocations: [allocation("40", metadata), allocation("25", trashed)]))
        let read = try FinancialEngineRead(
            ledger: book,
            basis: .init(
                spaceID: space, principal: .init(), storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: space, generation: .initial)))
        let day = try FinancialDate(year: 2026, month: 10, day: 1)
        let held = try NativePlanFundingPreparation.held(plan, currency: .eur, read: read, cutoff: day)
        #expect(try held == Money("40", currency: .eur))
    }
}
