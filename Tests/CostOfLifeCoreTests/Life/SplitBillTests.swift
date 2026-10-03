import CostOfLifeCore
import Testing

struct SplitBillTests {
    func fixture(amounts: [String]) throws -> (SplitBill, [BillShare]) {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let bill = try SplitBill(
            metadata: metadata, name: "Dinner", actual: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            total: Money("100", currency: .eur))
        let shares = try amounts.map { value in
            try BillShare(
                metadata: metadata, bill: ScopedReference(spaceID: metadata.spaceID, id: bill.id),
                definition: BillShareDefinition(
                    participant: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
                    amount: Money(value, currency: .eur), personal: false))
        }
        return (bill, shares)
    }

    @Test func sharesReconcileWithoutCashEffect() throws {
        let (bill, shares) = try fixture(amounts: ["60", "40"])
        #expect(try bill.reconciledShares(shares) == Money("100", currency: .eur))
    }

    @Test func excessiveSharesAreRejected() throws {
        let (bill, shares) = try fixture(amounts: ["60", "41"])
        #expect(throws: DomainValidationError.self) { try bill.reconciledShares(shares) }
    }
}

extension SplitBillTests {
    @Test func trashedShareCannotCompleteAnIncompletePartition() throws {
        let (bill, shares) = try fixture(amounts: ["60", "40"])
        let removedMetadata = try RecordMetadata(
            spaceID: bill.metadata.spaceID, createdAt: bill.metadata.createdAt,
            state: .trashed(removedAt: bill.metadata.updatedAt))
        let removed = try BillShare(metadata: removedMetadata, bill: shares[1].bill, definition: shares[1].definition)
        #expect(throws: DomainValidationError.self) { try bill.reconciledShares([shares[0], removed]) }
    }
}
