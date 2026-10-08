import Foundation
import Testing
import VeyrandiCore

struct CapitalLifecycleTests {
    @Test func archivedLotDisposalCountsButTrashDoesNot() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let lot = try CostLot(
            metadata: metadata, position: ScopedReference(spaceID: space, id: EntityID()),
            basis: LotBasis(acquired: FinancialDate(year: 2026, month: 10, day: 3), quantity: ExactDecimal("3")))
        let states: [LifecycleState] = [.active, .archived, .trashed(removedAt: Date(timeIntervalSince1970: 10))]
        for state in states {
            let child = try RecordMetadata.fixture(spaceID: space, createdAt: metadata.createdAt, state: state)
            let disposal = try LotDisposal(
                metadata: child, lot: ScopedReference(spaceID: space, id: lot.id),
                trade: ScopedReference(spaceID: space, id: EntityID()), quantity: ExactDecimal("2"))
            let expected = try ExactDecimal(state.hasFinancialEffect ? "1" : "3")
            #expect(try lot.remainingQuantity(after: [disposal]) == expected)
        }
    }
}
